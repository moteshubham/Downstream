import SwiftUI

@Observable @MainActor
final class DownloadWorker: Identifiable {
    let process = Downloader()
    var report: PlaylistReport
    var title = ""
    var thumbnail: URL?
    var author = ""
    var length = ""
    var item = ""
    var status = "Preparing…"
    var fraction: Double?
    var output: URL?
    var failure = ""
    var successful = false

    init(partition: Int?) {
        report = PlaylistReport(partition: partition)
    }

    func run(_ video: Video, folder: String, quality: Int, preview: Bool) async {
        guard !Task.isCancelled else { return }
        var destination: DownloadDestination?
        do {
            if !preview {
                do {
                    destination = try DownloadDestination(folder: folder)
                } catch {
                    failure = "Can’t write to this folder. " + error.localizedDescription
                    return
                }
            }
            let args = video.arguments(folder: destination?.staging.path ?? folder, quality: quality,
                                       preview: preview, partition: report.partition)
            for await rawLine in try process.lines(args) {
                guard !Task.isCancelled else { return }
                var line = rawLine
                if rawLine.hasPrefix("FILE:"), let destination {
                    do {
                        let saved = try destination.save(String(rawLine.dropFirst(5)))
                        line = "FILE:" + saved.path
                    } catch {
                        line = "ERROR: Couldn’t save the finished file. " + error.localizedDescription
                    }
                }
                if video.isPlaylist && !preview, let position = report.consume(line) {
                    item = position
                    title = ""
                    fraction = nil
                    status = "Checking video…"
                }
                if line.hasPrefix("TITLE:") { title = String(line.dropFirst(6)) }
                if line.hasPrefix("THUMB:"), let url = URL(string: String(line.dropFirst(6))),
                   url.scheme == "https", url.host != nil {
                    thumbnail = url
                }
                if line.hasPrefix("AUTHOR:") { author = String(line.dropFirst(7)) }
                if line.hasPrefix("LENGTH:") { length = String(line.dropFirst(7)) }
                if line.hasPrefix("FILE:") {
                    let path = String(line.dropFirst(5))
                    if FileManager.default.fileExists(atPath: path) {
                        output = URL(filePath: path)
                    }
                }
                if line.hasPrefix("[download] Sleeping "), let seconds = Double(line.split(separator: " ")[2]) {
                    fraction = nil
                    status = "YouTube requested a \(Int(seconds.rounded(.up)))s wait"
                }
                if line.hasPrefix("[Merger]") { status = "Combining video and audio…" }
                if line.hasPrefix("ERROR:") { failure = String(line.dropFirst(7)) }
                if line.hasPrefix("PROGRESS:") { progress(String(line.dropFirst(9))) }
            }
            guard !Task.isCancelled else { return }
            successful = process.succeeded
            if let destination, failure.isEmpty && successful {
                try? FileManager.default.removeItem(at: destination.staging)
            }
        } catch {
            failure = "Couldn’t launch yt-dlp. Check your Homebrew installation."
        }
        report.finish()
        fraction = 1
        status = successful ? "Finished" : "Finished with errors"
    }

    private func progress(_ line: String) {
        let fields = line.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        guard fields.count >= 3 else { return }
        let percent = Double(fields[0].replacingOccurrences(of: "%", with: ""))
        fraction = percent.map { min(1, max(0, $0 / 100)) }
        status = percent == 100 ? "Finishing stream…" : fields.prefix(3).filter { !["NA", "Unknown"].contains($0) }.joined(separator: "   ·   ")
    }
}
