import SwiftUI

@Observable @MainActor
final class Transfer: Identifiable {
    let folder: String
    let quality: Int
    let mode: OutputMode
    var caption: Caption?
    var transcript: URL?

    init(video: Video? = nil, folder: String = "", quality: Int = 0, mode: OutputMode = .video) {
        self.folder = folder
        self.quality = quality
        self.mode = mode
        self.link = video?.url.absoluteString ?? ""
    }

    var link = "" { didSet { if link != oldValue { inspect() } } }
    var videos: [Video] {
        let tokens = link.split { $0.isWhitespace }.map { String($0).trimmingCharacters(in: CharacterSet(charactersIn: ",")) }
        let parsed = tokens.compactMap { Video($0) }
        return parsed.count == tokens.count ? parsed : []
    }
    var video: Video? {
        let parsed = videos
        return parsed.count == 1 ? parsed.first : nil
    }
    var title = ""
    var thumbnail: URL?
    var author = ""
    var length = ""
    var busy = false
    var workers: [DownloadWorker] = []
    var status = ""
    var error = ""
    var saved: URL?
    var results: [PlaylistReport.Entry] = []
    var details = ""
    private var task: Task<Void, Never>?


    func cancel() {
        task?.cancel()
        task = nil
        for worker in workers { worker.process.stop() }
        workers = []
        status = busy ? "Download canceled" : ""
        busy = false
    }

    private func inspect() {
        cancel()
        title = ""
        thumbnail = nil
        caption = nil
        author = ""
        length = ""
        status = ""
        error = ""
        saved = nil
        results = []
        details = ""
        guard let video else { return }
        title = "Checking link…"
        start(video, folder: "", quality: 0, preview: true)
    }

    func download(folder: String, quality: Int, completion: @escaping () -> Void = {}) {
        guard let video, !busy else { return }
        cancel()
        saved = nil
        results = []
        details = ""
        error = ""
        busy = true
        status = "Preparing download…"
        if title == "Checking link…" { title = "" }
        start(video, folder: folder, quality: quality, preview: false, completion: completion)
    }

    private func start(_ video: Video, folder: String, quality: Int, preview: Bool, completion: @escaping () -> Void = {}) {
        task = Task {
            if preview { try? await Task.sleep(for: .milliseconds(600)) }
            guard !Task.isCancelled else { return }
            let parallel = video.parallelPlaylist && !preview
            let first = DownloadWorker(partition: parallel ? 1 : nil, mode: mode)
            let second = parallel ? DownloadWorker(partition: 2, mode: mode) : nil
            workers = [first, second].compactMap { $0 }
            async let other = second?.run(video, folder: folder, quality: quality, preview: preview)
            await first.run(video, folder: folder, quality: quality, preview: preview)
            await other
            guard !Task.isCancelled else { return }
            let failure = workers.map(\.failure).first { !$0.isEmpty } ?? ""
            let output = workers.compactMap(\.output).first
            let total = workers.map { $0.report.total }.max() ?? 0
            let successful = workers.allSatisfy(\.successful)
            results = workers.flatMap { $0.report.entries }.sorted { $0.id < $1.id }
            workers = []
            if !first.title.isEmpty && (preview || !video.isPlaylist) { title = first.title }
            if preview {
                caption = first.caption
                thumbnail = first.thumbnail
                author = first.author
                length = first.length
                if first.title.isEmpty {
                    title = "Preview unavailable"
                    if !failure.isEmpty {
                        details = failure
                        error = DownloadIssue.explain(failure)
                    }
                }
                return
            }
            busy = false
            status = ""
            details = failure
            transcript = first.transcript
            if video.isPlaylist, !results.isEmpty {
                saved = output?.deletingLastPathComponent()
                let count = results.filter { $0.file != nil }.count
                let skipped = results.count - count
                status = "Saved \(count) · Skipped \(skipped)"
                if mode == .both {
                    let texts = results.filter { $0.transcript != nil }.count
                    status += " · Transcripts: \(texts)"
                }
                if title.isEmpty { title = "Playlist results" }
                if total > results.count {
                    error = "The playlist stopped with \(total - results.count) videos unprocessed."
                } else if skipped == 0 && (!failure.isEmpty || !successful) {
                    error = DownloadIssue.explain(failure)
                }
            } else if let output, successful, failure.isEmpty {
                saved = output
                status = mode == .both || mode == .transcript ? "Saved · " + first.captionStatus : "Saved"
            } else if mode == .transcript && successful && failure.isEmpty && !first.captionStatus.isEmpty {
                status = first.captionStatus
            } else {
                error = DownloadIssue.explain(failure)
            }
            completion()
        }
    }
}
