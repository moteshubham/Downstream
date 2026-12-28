import SwiftUI

@Observable @MainActor
final class DownloadQueue {
    var active: Transfer?
    var waiting: [Transfer] = []
    var finished: [Transfer] = []

    func enqueue(_ draft: Transfer, folder: String, quality: Int, mode: OutputMode) {
        let videos = draft.videos
        guard !videos.isEmpty else { return }
        for video in videos {
            let job = Transfer(video: video, folder: folder, quality: quality, mode: mode)
            if videos.count == 1 {
                job.thumbnail = draft.thumbnail
                if draft.title != "Checking link…" && draft.title != "Preview unavailable" {
                    job.title = draft.title
                }
            }
            waiting.append(job)
        }
        draft.link = ""
        advance()
    }

    private func advance() {
        guard active == nil, !waiting.isEmpty else { return }
        let job = waiting.removeFirst()
        active = job
        job.download(folder: job.folder, quality: job.quality) { [weak self] in
            self?.complete()
        }
    }

    private func complete() {
        guard let active else { return }
        finished.insert(active, at: 0)
        self.active = nil
        advance()
    }

    func cancelActive() {
        active?.cancel()
        complete()
    }

    func stop() {
        waiting.removeAll()
        active?.cancel()
        active = nil
    }
}
