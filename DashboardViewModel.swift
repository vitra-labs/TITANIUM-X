import Foundation
import Combine
import MonitorPersistence
import UserNotifications
import os

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published private(set) var releases: [SoftwareRelease] = []
    @Published private(set) var releaseHistory: [SoftwareRelease] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var lastRefreshNewReleaseCount = 0

    private let feedService = AppleReleaseFeedService()
    private let logger = Logger(subsystem: "com.iosupdatemonitor.mac", category: "update-tracker")
    private let cacheStore: AsyncAtomicJSONStore<CachedFeed>?
    private let legacyCacheStore: AsyncAtomicJSONStore<[SoftwareRelease]>?
    private var hasLoadedCache = false

    private struct CachedFeed: Codable, Sendable {
        let releases: [SoftwareRelease]
        let updatedAt: Date?
        let history: [SoftwareRelease]?
    }

    private enum FeedError: LocalizedError {
        case emptyFeed

        var errorDescription: String? {
            "Il feed Apple non contiene release leggibili."
        }
    }

    init() {
        let cacheURL = Self.releaseCacheURL()
        cacheStore = cacheURL.map { AsyncAtomicJSONStore<CachedFeed>(fileURL: $0) }
        legacyCacheStore = cacheURL.map { AsyncAtomicJSONStore<[SoftwareRelease]>(fileURL: $0) }
    }

    private static func releaseCacheURL() -> URL? {
        guard let supportDirectory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else { return nil }
        return supportDirectory
            .appendingPathComponent("iOSUpdateMonitor", isDirectory: true)
            .appendingPathComponent("releases-cache.json")
    }

    var iosReleases: [SoftwareRelease] {
        releases.filter { ["iOS", "iPadOS"].contains($0.platform) }
    }

    var betaCount: Int {
        releases.filter { $0.channel == "Beta" }.count
    }

    func loadCacheIfNeeded() async {
        guard !hasLoadedCache else { return }
        hasLoadedCache = true

        guard let cacheStore else { return }
        do {
            guard let cached = try await cacheStore.load() else { return }
            releases = cached.releases.filter { $0.publishedAt != .distantPast }
            releaseHistory = (cached.history ?? cached.releases)
                .filter { $0.publishedAt != .distantPast }
            lastUpdated = cached.updatedAt
        } catch {
            guard let legacyCacheStore else {
                logger.error("Could not read release cache: \(error.localizedDescription, privacy: .public)")
                return
            }
            do {
                guard let legacy = try await legacyCacheStore.load() else {
                    logger.error("Could not decode release cache: \(error.localizedDescription, privacy: .public)")
                    return
                }
                releases = legacy.filter { $0.publishedAt != .distantPast }
                releaseHistory = releases
            } catch {
                logger.error("Could not restore release cache: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    func refresh() async {
        await loadCacheIfNeeded()
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let fetched = try await feedService.fetchReleases()
            guard !fetched.isEmpty else { throw FeedError.emptyFeed }

            let knownIDs = Set(releases.map(\.id))
            let discovered = releases.isEmpty ? [] : fetched.filter { !knownIDs.contains($0.id) }
            lastRefreshNewReleaseCount = discovered.count
            releases = fetched
            releaseHistory = mergedHistory(existing: releaseHistory, incoming: fetched)
            lastUpdated = Date()
            if let cacheStore {
                let snapshot = CachedFeed(
                    releases: releases,
                    updatedAt: lastUpdated,
                    history: releaseHistory
                )
                do {
                    try await cacheStore.save(snapshot)
                } catch {
                    logger.error("Could not save release cache: \(error.localizedDescription, privacy: .public)")
                }
            }
            isLoading = false
            if !discovered.isEmpty,
               UserDefaults.standard.object(forKey: "monitor.releaseNotifications") as? Bool ?? true {
                await notifyNewReleases(discovered)
            }
        } catch {
            logger.error("Refresh Apple releases failed: \(error.localizedDescription, privacy: .public)")
            errorMessage = "Aggiornamento non riuscito: \(error.localizedDescription). Mostro gli ultimi dati salvati, se disponibili."
        }
    }

    private func notifyNewReleases(_ newReleases: [SoftwareRelease]) async {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }

        for release in newReleases.prefix(10) {
            let content = UNMutableNotificationContent()
            let english = UserDefaults.standard.string(forKey: "monitor.language") == "en"
            content.title = english ? "New Apple release" : "Nuova release Apple"
            content.body = release.title
            content.sound = .default

            let request = UNNotificationRequest(
                identifier: "release-\(release.id)",
                content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            )
            do {
                try await center.add(request)
            } catch {
                logger.error("Could not schedule release notification: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    private func mergedHistory(existing: [SoftwareRelease], incoming: [SoftwareRelease]) -> [SoftwareRelease] {
        var unique: [String: SoftwareRelease] = [:]
        for release in existing + incoming {
            unique[release.id] = release
        }
        return unique.values
            .sorted { $0.publishedAt > $1.publishedAt }
            .prefix(2_000)
            .map { $0 }
    }

}
