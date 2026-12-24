import Foundation

final class Downloader: Sendable {
    private let process = Process()

    func stop() {
        if process.isRunning { process.terminate() }
    }

    func lines(_ arguments: [String]) throws -> AsyncStream<String> {
        let paths = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]
        let tool = paths.map { $0 + "/yt-dlp" }.first(where: FileManager.default.isExecutableFile)
        guard let tool else { throw CocoaError(.fileNoSuchFile) }
        process.executableURL = URL(filePath: tool)
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = paths.joined(separator: ":") + ":" + (env["PATH"] ?? "")
        env["PYTHONUNBUFFERED"] = "1"
        process.environment = env
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        let finished = DispatchGroup()
        finished.enter()
        process.terminationHandler = { _ in finished.leave() }
        try process.run()
        return AsyncStream { continuation in
            DispatchQueue.global(qos: .utility).async {
                var buffer = Data()
                let reader = pipe.fileHandleForReading
                while true {
                    let data = reader.availableData
                    if data.isEmpty { break }
                    buffer.append(data)
                    while let newline = buffer.firstIndex(of: 10) {
                        continuation.yield(String(decoding: buffer[..<newline], as: UTF8.self))
                        buffer.removeSubrange(...newline)
                    }
                }
                if !buffer.isEmpty { continuation.yield(String(decoding: buffer, as: UTF8.self)) }
                finished.wait()
                continuation.finish()
            }
        }
    }

    var succeeded: Bool { process.terminationStatus == 0 }
}
