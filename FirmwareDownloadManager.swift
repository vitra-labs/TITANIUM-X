import Foundation
import Combine
import CryptoKit
import MonitorSecurity
import MonitorPersistence
import os

struct FirmwareDownloadJob: Identifiable, Codable {
    let id: UUID
    let title: String
    let sourceURL: URL?
    let destination: URL
    let isSigned: Bool
    let deviceIdentifier: String?
    var progress: Double
    var downloadedBytes: Int64
    var totalBytes: Int64?
    var speedBytesPerSecond: Double?
    var estimatedSecondsRemaining: Double?
    var status: String
    var error: String?
}

@MainActor
final class FirmwareDownloadManager: NSObject, ObservableObject, URLSessionDownloadDelegate {
    @Published private(set) var jobs: [FirmwareDownloadJob] = []

    private struct PendingDownload: Codable {
        let id: UUID
        let url: URL
        let title: String
        let expectedSHA256: String?
        let expectedFileSize: Int64?
        let isSigned: Bool
        let deviceIdentifier: String?
        let destinationDirectory: URL
        var hasSecurityScope: Bool
        var resumeData: Data?
        var resumeAttempted = false
    }

    private typealias PersistedState = DownloadQueueArchive<FirmwareDownloadJob, PendingDownload>

    private var pending: [PendingDownload] = []
    private var paused: [UUID: PendingDownload] = [:]
    private var active: PendingDownload?
    private var activeTaskIdentifier: Int?
    private var activeTask: URLSessionDownloadTask?
    private var lastProgressUpdateAt: Date?
    private var lastProgressBytes: Int64 = 0
    private var cancelledJobIDs: Set<UUID> = []
    private var pausingJobIDs: Set<UUID> = []
    private var session: URLSession!
    private let logger = Logger(subsystem: "com.iosupdatemonitor.mac", category: "downloads")

    override init() {
        super.init()
        let delegateQueue = OperationQueue()
        delegateQueue.name = "com.iosupdatemonitor.download-delegate"
        delegateQueue.maxConcurrentOperationCount = 1
        session = URLSession(configuration: .default, delegate: self, delegateQueue: delegateQueue)
        restorePersistedState()
    }

    /// Returns a message when the request is rejected or duplicates an existing job.
    func download(
        from remoteURL: URL,
        title: String,
        expectedSHA256: String? = nil,
        expectedFileSize: Int64? = nil,
        isSigned: Bool = false,
        deviceIdentifier: String? = nil,
        destinationDirectory: URL
    ) -> String? {
        guard FirmwareCatalogService.isAppleDownloadURL(remoteURL) else {
            return FirmwareDownloadError.untrustedDownloadHost.localizedDescription
        }

        if let checksum = expectedSHA256, !checksum.isEmpty,
           !FirmwareArtifactValidation.isValidSHA256(checksum) {
            return FirmwareDownloadError.invalidChecksum.localizedDescription
        }

        let standardizedURL = remoteURL.absoluteURL.standardized
        if let duplicate = jobs.first(where: { job in
            guard let sourceURL = job.sourceURL else { return false }
            let sameResource = sourceURL.absoluteURL.standardized.absoluteString
                == standardizedURL.absoluteString
            let existingFile = job.status.hasPrefix("Completato")
                && FileManager.default.fileExists(atPath: job.destination.path)
            return sameResource && job.status != "Errore"
                && (!job.status.hasPrefix("Completato") || existingFile)
        }) {
            return "Questo firmware è già in coda o è stato scaricato: \(duplicate.destination.path)"
        }

        guard pending.count + paused.count + (active == nil ? 0 : 1) < 8 else {
            return "La coda è piena. Attendi che termini un download prima di aggiungerne altri."
        }
        guard jobs.count < 100 else {
            return "Il gestore contiene 100 elementi. Rimuovi i download terminati o gli errori per continuare."
        }

        let hasSecurityScope = destinationDirectory.startAccessingSecurityScopedResource()
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(
            atPath: destinationDirectory.path,
            isDirectory: &isDirectory
        ), isDirectory.boolValue else {
            if hasSecurityScope {
                destinationDirectory.stopAccessingSecurityScopedResource()
            }
            return "La cartella scelta non è più disponibile."
        }

        let id = UUID()
        let job = PendingDownload(
            id: id,
            url: standardizedURL,
            title: title,
            expectedSHA256: expectedSHA256,
            expectedFileSize: expectedFileSize,
            isSigned: isSigned,
            deviceIdentifier: deviceIdentifier,
            destinationDirectory: destinationDirectory,
            hasSecurityScope: hasSecurityScope,
            resumeData: nil
        )
        jobs.insert(
            FirmwareDownloadJob(
                id: id,
                title: title,
                sourceURL: standardizedURL,
                destination: destinationDirectory,
                isSigned: isSigned,
                deviceIdentifier: deviceIdentifier,
                progress: 0,
                downloadedBytes: 0,
                totalBytes: expectedFileSize,
                speedBytesPerSecond: nil,
                estimatedSecondsRemaining: nil,
                status: "In coda",
                error: nil
            ),
            at: 0
        )
        pending.append(job)
        startNextIfNeeded()
        persistState()
        return nil
    }

    func cancelDownload(for jobID: UUID) {
        if active?.id == jobID {
            cancelledJobIDs.insert(jobID)
            update(jobID, status: "Annullamento…", progress: 0, error: nil)
            activeTask?.cancel()
            return
        }

        if let item = paused.removeValue(forKey: jobID) {
            releaseSecurityScope(for: item)
            jobs.removeAll { $0.id == jobID }
            persistState()
            return
        }

        guard let index = pending.firstIndex(where: { $0.id == jobID }) else { return }
        let item = pending.remove(at: index)
        releaseSecurityScope(for: item)
        jobs.removeAll { $0.id == jobID }
        persistState()
    }

    func pauseDownload(for jobID: UUID) {
        guard active?.id == jobID, let activeTask else { return }
        pausingJobIDs.insert(jobID)
        update(jobID, status: "Salvataggio ripresa…", progress: jobs.first(where: { $0.id == jobID })?.progress ?? 0, error: nil)
        activeTask.cancel(byProducingResumeData: { [weak self] resumeData in
            Task { @MainActor [weak self] in
                guard let self, self.active?.id == jobID, let item = self.active else { return }
                self.pausingJobIDs.remove(jobID)
                self.releaseSecurityScope(for: item)
                self.active = nil
                self.activeTask = nil
                self.activeTaskIdentifier = nil
                var pausedItem = item
                pausedItem.hasSecurityScope = false
                pausedItem.resumeData = resumeData
                self.paused[jobID] = pausedItem
                self.update(
                    jobID,
                    status: resumeData == nil ? "In pausa · il server non ha fornito dati di ripresa" : "In pausa",
                    progress: self.jobs.first(where: { $0.id == jobID })?.progress ?? 0,
                    error: nil
                )
                self.persistState()
                self.startNextIfNeeded()
            }
        })
    }

    func resumeDownload(for jobID: UUID) {
        guard var item = paused.removeValue(forKey: jobID) else { return }
        item.hasSecurityScope = item.destinationDirectory.startAccessingSecurityScopedResource()
        if item.resumeData == nil {
            updateTransfer(jobID, progress: 0, downloadedBytes: 0, totalBytes: item.expectedFileSize,
                           speedBytesPerSecond: nil, estimatedSecondsRemaining: nil)
            update(jobID, status: "In coda · riavvio da capo", progress: 0, error: nil)
        } else {
            update(jobID, status: "In coda", progress: jobs.first(where: { $0.id == jobID })?.progress ?? 0, error: nil)
        }
        pending.append(item)
        persistState()
        startNextIfNeeded()
    }

    func deleteDownloadedFile(for jobID: UUID) -> String? {
        guard let index = jobs.firstIndex(where: { $0.id == jobID }) else { return nil }
        let job = jobs[index]
        guard job.status.hasPrefix("Completato") else {
            // An active transfer owns both a URLSession task and a security-scoped
            // destination. Route deletion through cancellation so its delegate
            // callback can release those resources and remove the job safely.
            if active?.id == jobID {
                cancelDownload(for: jobID)
                return nil
            }
            if let pendingIndex = pending.firstIndex(where: { $0.id == jobID }) {
                releaseSecurityScope(for: pending.remove(at: pendingIndex))
            }
            if let pausedItem = paused.removeValue(forKey: jobID) {
                releaseSecurityScope(for: pausedItem)
            }
            jobs.remove(at: index)
            persistState()
            return nil
        }

        let directory = job.destination.deletingLastPathComponent()
        let hasSecurityScope = directory.startAccessingSecurityScopedResource()
        defer {
            if hasSecurityScope {
                directory.stopAccessingSecurityScopedResource()
            }
        }

        do {
            try FileManager.default.removeItem(at: job.destination)
            jobs.remove(at: index)
            persistState()
            return nil
        } catch {
            return "Impossibile eliminare il file: \(error.localizedDescription)"
        }
    }

    private func startNextIfNeeded() {
        guard active == nil, !pending.isEmpty else { return }
        var item = pending.removeFirst()
        item.hasSecurityScope = item.destinationDirectory.startAccessingSecurityScopedResource()
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(
            atPath: item.destinationDirectory.path,
            isDirectory: &isDirectory
        ), isDirectory.boolValue else {
            releaseSecurityScope(for: item)
            update(item.id, status: "Errore", progress: 0, error: "La cartella di destinazione non è disponibile.")
            persistState()
            startNextIfNeeded()
            return
        }
        active = item
        lastProgressUpdateAt = nil
        lastProgressBytes = 0
        let startingProgress = item.resumeData == nil
            ? 0
            : jobs.first(where: { $0.id == item.id })?.progress ?? 0
        update(item.id, status: "Download in corso", progress: startingProgress, error: nil)

        var request = URLRequest(url: item.url)
        request.timeoutInterval = 60 * 60
        request.setValue("iOSUpdateMonitor/1.0 macOS", forHTTPHeaderField: "User-Agent")
        let task: URLSessionDownloadTask
        if let resumeData = item.resumeData {
            task = session.downloadTask(withResumeData: resumeData)
            item.resumeData = nil
            item.resumeAttempted = true
        } else {
            task = session.downloadTask(with: request)
            item.resumeAttempted = false
        }
        active = item
        activeTask = task
        activeTaskIdentifier = task.taskIdentifier
        task.resume()
        persistState()
    }

    nonisolated func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        guard let redirectedURL = request.url,
              FirmwareCatalogService.isAppleDownloadURL(redirectedURL) else {
            completionHandler(nil)
            return
        }
        completionHandler(request)
    }

    nonisolated func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        let progress = totalBytesExpectedToWrite > 0
            ? min(1, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)) : 0
        let taskIdentifier = downloadTask.taskIdentifier
        Task { @MainActor [weak self] in
            guard let self, self.activeTaskIdentifier == taskIdentifier,
                  let active = self.active else { return }
            let now = Date()
            if progress < 1,
               let lastProgressUpdateAt = self.lastProgressUpdateAt,
               now.timeIntervalSince(lastProgressUpdateAt) < 0.25 {
                return
            }
            let elapsed = self.lastProgressUpdateAt.map { now.timeIntervalSince($0) } ?? 0
            let bytesDelta = max(0, totalBytesWritten - self.lastProgressBytes)
            let speed = elapsed > 0 ? Double(bytesDelta) / elapsed : nil
            let expected = totalBytesExpectedToWrite > 0 ? totalBytesExpectedToWrite : nil
            let remaining = expected.flatMap { expectedBytes -> Double? in
                guard let speed, speed > 0, expectedBytes > totalBytesWritten else { return nil }
                return Double(expectedBytes - totalBytesWritten) / speed
            }
            self.lastProgressUpdateAt = now
            self.lastProgressBytes = totalBytesWritten
            self.updateTransfer(
                active.id,
                progress: progress,
                downloadedBytes: totalBytesWritten,
                totalBytes: expected ?? active.expectedFileSize,
                speedBytesPerSecond: speed,
                estimatedSecondsRemaining: remaining
            )
        }
    }

    nonisolated func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        let response = downloadTask.response as? HTTPURLResponse
        let finalURL = response?.url
        let statusCode = response?.statusCode ?? 0
        let taskIdentifier = downloadTask.taskIdentifier
        let stagingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("ioum-\(UUID().uuidString).partial")

        do {
            do {
                try FileManager.default.moveItem(at: location, to: stagingURL)
            } catch {
                // URLSession and the system temporary directory can be on different volumes.
                try FileManager.default.copyItem(at: location, to: stagingURL)
                try FileManager.default.removeItem(at: location)
            }
            Task { @MainActor [weak self] in
                await self?.finishDownload(
                    stagingURL: stagingURL,
                    finalURL: finalURL,
                    statusCode: statusCode,
                    taskIdentifier: taskIdentifier
                )
            }
        } catch {
            let message = error.localizedDescription
            Task { @MainActor [weak self] in
                self?.failActive(message, taskIdentifier: taskIdentifier)
            }
        }
    }

    nonisolated func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        guard let error else { return }
        let message = error.localizedDescription
        let taskIdentifier = task.taskIdentifier
        Task { @MainActor [weak self] in
            self?.failActive(message, taskIdentifier: taskIdentifier)
        }
    }

    private func finishDownload(
        stagingURL: URL,
        finalURL: URL?,
        statusCode: Int,
        taskIdentifier: Int
    ) async {
        guard activeTaskIdentifier == taskIdentifier, let item = active else {
            try? FileManager.default.removeItem(at: stagingURL)
            return
        }
        if cancelledJobIDs.remove(item.id) != nil {
            try? FileManager.default.removeItem(at: stagingURL)
            removeActive(item)
            return
        }

        guard (200..<300).contains(statusCode) else {
            try? FileManager.default.removeItem(at: stagingURL)
            if statusCode == 416, item.resumeAttempted {
                restartFromBeginning(item)
                return
            }
            finishActive(
                item,
                status: "Errore",
                progress: 0,
                error: FirmwareDownloadError.httpStatus(statusCode).localizedDescription
            )
            return
        }
        guard let finalURL, FirmwareCatalogService.isAppleDownloadURL(finalURL) else {
            try? FileManager.default.removeItem(at: stagingURL)
            finishActive(
                item,
                status: "Errore",
                progress: 0,
                error: FirmwareDownloadError.untrustedDownloadHost.localizedDescription
            )
            return
        }

        update(item.id, status: "Verifica integrità", progress: jobs.first(where: { $0.id == item.id })?.progress ?? 0, error: nil)
        do {
            if let expectedSize = item.expectedFileSize, expectedSize > 0 {
                let attributes = try FileManager.default.attributesOfItem(atPath: stagingURL.path)
                let actualSize = (attributes[.size] as? NSNumber)?.int64Value ?? -1
                guard FirmwareArtifactValidation.matchesFileSize(expected: expectedSize, actual: actualSize) else {
                    throw FirmwareDownloadError.sizeMismatch(expected: expectedSize, actual: actualSize)
                }
            }
            if let checksum = item.expectedSHA256, !checksum.isEmpty {
                let actual = try await Task.detached(priority: .utility) {
                    try Self.sha256(of: stagingURL)
                }.value
                guard FirmwareArtifactValidation.matchesSHA256(expected: checksum, actual: actual) else {
                    throw FirmwareDownloadError.checksumMismatch
                }
            }

            if cancelledJobIDs.remove(item.id) != nil {
                try? FileManager.default.removeItem(at: stagingURL)
                removeActive(item)
                return
            }

            let destination = uniqueDestination(for: item.url, in: item.destinationDirectory)
            try installDownloadedFile(stagingURL, at: destination)
            let status = item.expectedSHA256 == nil || item.expectedSHA256?.isEmpty == true
                ? "Completato · checksum non disponibile" : "Completato · SHA-256 verificato"
            updateDestination(item.id, destination: destination)
            finishActive(item, status: status, progress: 1, error: nil)
        } catch {
            try? FileManager.default.removeItem(at: stagingURL)
            finishActive(item, status: "Errore", progress: 0, error: error.localizedDescription)
        }
    }

    private func failActive(_ message: String, taskIdentifier: Int) {
        guard activeTaskIdentifier == taskIdentifier, let item = active else { return }
        guard !pausingJobIDs.contains(item.id) else { return }
        if cancelledJobIDs.remove(item.id) != nil {
            removeActive(item)
        } else if item.resumeAttempted {
            restartFromBeginning(item)
        } else {
            finishActive(item, status: "Errore", progress: 0, error: message)
        }
    }

    private func restartFromBeginning(_ item: PendingDownload) {
        releaseSecurityScope(for: item)
        var freshItem = item
        freshItem.hasSecurityScope = false
        freshItem.resumeData = nil
        freshItem.resumeAttempted = false
        active = nil
        activeTask = nil
        activeTaskIdentifier = nil
        pending.insert(freshItem, at: 0)
        updateTransfer(item.id, progress: 0, downloadedBytes: 0, totalBytes: item.expectedFileSize,
                       speedBytesPerSecond: nil, estimatedSecondsRemaining: nil)
        update(item.id, status: "In coda · ripresa non valida, riavvio da capo", progress: 0, error: nil)
        persistState()
        startNextIfNeeded()
    }

    private func finishActive(
        _ item: PendingDownload,
        status: String,
        progress: Double,
        error: String?
    ) {
        update(item.id, status: status, progress: progress, error: error)
        releaseSecurityScope(for: item)
        active = nil
        activeTask = nil
        activeTaskIdentifier = nil
        persistState()
        startNextIfNeeded()
    }

    private func removeActive(_ item: PendingDownload) {
        releaseSecurityScope(for: item)
        jobs.removeAll { $0.id == item.id }
        active = nil
        activeTask = nil
        activeTaskIdentifier = nil
        persistState()
        startNextIfNeeded()
    }

    private func releaseSecurityScope(for item: PendingDownload) {
        if item.hasSecurityScope {
            item.destinationDirectory.stopAccessingSecurityScopedResource()
        }
    }

    private func installDownloadedFile(_ stagingURL: URL, at destination: URL) throws {
        let fileManager = FileManager.default
        do {
            try fileManager.moveItem(at: stagingURL, to: destination)
        } catch {
            // The chosen folder may be on another volume, where moveItem cannot rename.
            let partialURL = destination.appendingPathExtension(UUID().uuidString + ".partial")
            do {
                try fileManager.copyItem(at: stagingURL, to: partialURL)
                try fileManager.moveItem(at: partialURL, to: destination)
                try fileManager.removeItem(at: stagingURL)
            } catch {
                try? fileManager.removeItem(at: partialURL)
                throw error
            }
        }
    }

    private func uniqueDestination(for url: URL, in folder: URL) -> URL {
        let base = safeFilename(url.lastPathComponent, fallback: "firmware.ipsw")
        let ext = (base as NSString).pathExtension
        let stem = (base as NSString).deletingPathExtension
        var candidate = folder.appendingPathComponent(base)
        var suffix = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            let name = ext.isEmpty ? "\(stem)-\(suffix)" : "\(stem)-\(suffix).\(ext)"
            candidate = folder.appendingPathComponent(name)
            suffix += 1
        }
        return candidate
    }

    private func safeFilename(_ name: String, fallback: String) -> String {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-")
        let cleaned = String(name.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" })
        return cleaned.isEmpty || cleaned == "." || cleaned == ".." ? fallback : cleaned
    }

    private func updateTransfer(
        _ id: UUID,
        progress: Double,
        downloadedBytes: Int64,
        totalBytes: Int64?,
        speedBytesPerSecond: Double?,
        estimatedSecondsRemaining: Double?
    ) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else { return }
        jobs[index].status = "Download in corso"
        jobs[index].progress = progress
        jobs[index].downloadedBytes = downloadedBytes
        jobs[index].totalBytes = totalBytes
        jobs[index].speedBytesPerSecond = speedBytesPerSecond
        jobs[index].estimatedSecondsRemaining = estimatedSecondsRemaining
        jobs[index].error = nil
    }

    private func update(_ id: UUID, status: String, progress: Double, error: String?) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else { return }
        jobs[index].status = status
        jobs[index].progress = progress
        jobs[index].error = error
    }

    private func updateDestination(_ id: UUID, destination: URL) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else { return }
        jobs[index] = FirmwareDownloadJob(
            id: jobs[index].id,
            title: jobs[index].title,
            sourceURL: jobs[index].sourceURL,
            destination: destination,
            isSigned: jobs[index].isSigned,
            deviceIdentifier: jobs[index].deviceIdentifier,
            progress: jobs[index].progress,
            downloadedBytes: jobs[index].downloadedBytes,
            totalBytes: jobs[index].totalBytes,
            speedBytesPerSecond: jobs[index].speedBytesPerSecond,
            estimatedSecondsRemaining: jobs[index].estimatedSecondsRemaining,
            status: jobs[index].status,
            error: jobs[index].error
        )
    }

    nonisolated private static func sha256(of file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let data = handle.readData(ofLength: 1024 * 1024)
            if data.isEmpty { break }
            hasher.update(data: data)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private var persistenceURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("iOSUpdateMonitor", isDirectory: true)
            .appendingPathComponent("download-queue.json")
    }

    private var queueStore: AtomicJSONStore<PersistedState>? {
        persistenceURL.map { AtomicJSONStore(fileURL: $0) }
    }

    private func persistState() {
        var savedPending = pending
        if var active {
            active.hasSecurityScope = false
            savedPending.insert(active, at: 0)
        }
        savedPending = savedPending.map { item in
            var value = item
            value.hasSecurityScope = false
            return value
        }
        let savedPaused = paused.values.map { item -> PendingDownload in
            var value = item
            value.hasSecurityScope = false
            return value
        }

        guard let queueStore else {
            logger.error("Unable to persist download queue: Application Support directory is unavailable")
            return
        }
        do {
            let state = PersistedState(schemaVersion: 1, jobs: jobs, pending: savedPending, paused: savedPaused)
            try queueStore.save(state)
        } catch {
            logger.error("Unable to persist download queue: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func restorePersistedState() {
        guard let persistenceURL,
              let queueStore,
              FileManager.default.fileExists(atPath: persistenceURL.path) else { return }
        do {
            guard let state = try queueStore.load() else { return }
            guard state.schemaVersion == 1 else {
                logger.error("Unsupported download queue schema version: \(state.schemaVersion, privacy: .public)")
                return
            }
            jobs = state.jobs
            pending = state.pending.map { item in
                var restored = item
                restored.hasSecurityScope = false
                return restored
            }
            paused = [:]
            for item in state.paused {
                var restored = item
                restored.hasSecurityScope = false
                paused[restored.id] = restored
            }

            for index in jobs.indices where jobs[index].status == "Download in corso"
                || jobs[index].status == "Verifica integrità" {
                jobs[index].progress = 0
                jobs[index].downloadedBytes = 0
                jobs[index].speedBytesPerSecond = nil
                jobs[index].estimatedSecondsRemaining = nil
                jobs[index].status = "In coda · riavvio da capo"
            }
            for index in jobs.indices where jobs[index].status == "In coda" {
                jobs[index].status = "In coda · ripristinato"
            }
            logger.info("Restored \(self.pending.count) queued and \(self.paused.count) paused downloads")
            startNextIfNeeded()
        } catch {
            logger.error("Unable to restore download queue: \(error.localizedDescription, privacy: .public)")
        }
    }
}
