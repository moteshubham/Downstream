import SwiftUI

struct QueueItem: View {
    let job: Transfer
    let action: String?
    let perform: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()
            HStack {
                if let thumbnail = job.thumbnail {
                    AsyncImage(url: thumbnail) { image in
                        image.resizable().scaledToFill()
                    } placeholder: { Color.secondary.opacity(0.1) }
                    .frame(width: 64, height: 36).clipShape(.rect(cornerRadius: 6))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(job.title.isEmpty ? job.link : job.title)
                        .fontWeight(.medium).lineLimit(1).truncationMode(.middle).help(job.link)
                    let quality = job.quality == 0 ? "Best" : "\(job.quality)p"
                    let format = switch job.mode {
                    case .audio: "MP3"
                    case .video: quality
                    case .both: quality + " + TXT"
                    case .transcript: "TXT"
                    }
                    Text(format + " · " + URL(filePath: job.folder).lastPathComponent)
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1).help(job.folder)
                }
                Spacer()
                if let action {
                    Button(action, action: perform).controlSize(.small)
                } else if let saved = job.saved {
                    if job.results.isEmpty, let file = job.transcript { CopyTranscript(file: file) }
                    Button("Show in Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([saved])
                    }.controlSize(.small)
                }
            }
            ForEach(job.workers) { worker in
                HStack {
                    Text(worker.item).fontWeight(.medium)
                    Text(worker.title).lineLimit(1)
                    Spacer()
                    Text(worker.status).monospacedDigit().fixedSize()
                }.font(.caption)
                ProgressView(value: worker.fraction).progressViewStyle(.linear)
            }
            if !job.busy && !job.status.isEmpty {
                Text(job.status).foregroundStyle(job.saved == nil ? Color.secondary : Color.green)
            }
            if !job.error.isEmpty {
                Text(job.error).foregroundStyle(.red).textSelection(.enabled)
                if !job.details.isEmpty {
                    DisclosureGroup("Details") { Text(job.details).font(.caption).textSelection(.enabled) }
                }
            }
            if !job.results.isEmpty {
                DisclosureGroup("Playlist results") { PlaylistResults(entries: job.results) }
            }
        }
    }
}
