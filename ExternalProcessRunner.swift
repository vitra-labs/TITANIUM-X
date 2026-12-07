import Foundation
import Darwin

enum ExternalProcessRunner {
    struct Result {
        let output: String
        let terminationStatus: Int32
    }

    enum Failure: LocalizedError {
        case timedOut(TimeInterval)

        var errorDescription: String? {
            switch self {
            case .timedOut(let timeout):
                "Il processo è stato interrotto dopo \(Int(timeout)) secondi senza terminare."
            }
        }
    }

    static func run(
        executable: URL,
        arguments: [String],
        timeout: TimeInterval = 30
    ) throws -> Result {
        let process = Process()
        let outputPipe = Pipe()
        process.executableURL = executable
        process.arguments = arguments
        process.standardOutput = outputPipe
        process.standardError = outputPipe
        process.standardInput = FileHandle.nullDevice

        try process.run()

        let outputLock = NSLock()
        var outputData = Data()
        let readerFinished = DispatchGroup()
        readerFinished.enter()
        DispatchQueue.global(qos: .utility).async {
            let data = outputPipe.fileHandleForReading.readDataToEndOfFile()
            outputLock.lock()
            outputData = data
            outputLock.unlock()
            readerFinished.leave()
        }

        let timeoutLock = NSLock()
        var didTimeOut = false
        let timer = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        timer.schedule(deadline: .now() + max(1, timeout))
        timer.setEventHandler {
            guard process.isRunning else { return }
            timeoutLock.lock()
            didTimeOut = true
            timeoutLock.unlock()
            process.terminate()
            let processIdentifier = process.processIdentifier
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 2) {
                if process.isRunning {
                    _ = Darwin.kill(processIdentifier, SIGKILL)
                }
            }
        }
        timer.resume()

        process.waitUntilExit()
        timer.cancel()
        readerFinished.wait()

        timeoutLock.lock()
        let timedOut = didTimeOut
        timeoutLock.unlock()
        guard !timedOut else { throw Failure.timedOut(timeout) }

        outputLock.lock()
        let capturedOutput = outputData
        outputLock.unlock()
        return Result(
            output: String(data: capturedOutput, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
            terminationStatus: process.terminationStatus
        )
    }
}
