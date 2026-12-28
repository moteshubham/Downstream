import SwiftUI

struct LinkPreview: View {
    let video: Video
    let model: Transfer

    private var source: String {
        guard video.isPlaylist else { return video.source }
        let count = Int(model.length)
        let label = count.map { $0 == 1 ? "1 video" : "\($0) videos" }
        return "YouTube playlist" + (label.map { " · " + $0 } ?? "")
    }

    var body: some View {
        HStack(spacing: 13) {
            AsyncImage(url: model.thumbnail) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    ZStack {
                        Color.secondary.opacity(0.1)
                        Image(systemName: video.isPlaylist ? "rectangle.stack" : "play.rectangle")
                            .font(.title2).foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: 128, height: 72)
            .clipped()
            .overlay(alignment: .bottomTrailing) {
                if !video.isPlaylist && !model.length.isEmpty {
                    Text(model.length).font(.caption.monospacedDigit().bold())
                        .foregroundStyle(.white).padding(.horizontal, 5).padding(.vertical, 2)
                        .background(.black.opacity(0.8), in: .rect(cornerRadius: 4)).padding(5)
                }
            }
            .clipShape(.rect(cornerRadius: 9))
            .help(video.isPlaylist ? "First video in this playlist" : "Video thumbnail")

            VStack(alignment: .leading, spacing: 4) {
                Text(source).font(.callout.weight(.semibold)).foregroundStyle(.blue).lineLimit(1)
                Text(model.title).font(.headline).lineLimit(2).help(model.title)
                if !model.author.isEmpty {
                    Text(model.author).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            if let caption = model.caption {
                VStack(alignment: .trailing, spacing: 5) {
                    Text(caption.label).font(.caption).foregroundStyle(.secondary)
                    CopyTranscript(caption: caption)
                }
            } else if !video.isPlaylist && !model.title.isEmpty && model.title != "Checking link…" && model.title != "Preview unavailable" {
                Text("No caption").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.top, 4)
    }
}

struct CopyTranscript: View {
    var caption: Caption?
    var file: URL?
    @ViewState private var copying = false
    @ViewState private var label = "Copy Transcript"
    @ViewState private var issue: String?

    var body: some View {
        Button(copying ? "Copying…" : label) { copying = true }
            .controlSize(.small).disabled(copying)
            .task(id: label) {
                guard label != "Copy Transcript" else { return }
                try? await Task.sleep(for: .seconds(2))
                if !Task.isCancelled { label = "Copy Transcript" }
            }
            .alert("Couldn’t copy transcript", isPresented: Binding(
                get: { issue != nil }, set: { if !$0 { issue = nil } }
            )) { Button("OK") { issue = nil } } message: { Text(issue ?? "") }
            .task(id: copying) {
                guard copying else { return }
                defer { copying = false }
                do {
                    let text: String
                    if let file {
                        text = try await Task.detached { try String(contentsOf: file, encoding: .utf8) }.value
                    } else if let caption {
                        text = try await caption.text()
                    } else { return }
                    try Task.checkCancellation()
                    NSPasteboard.general.clearContents()
                    label = NSPasteboard.general.setString(text, forType: .string) ? "Copied" : "Copy failed"
                } catch {
                    guard !Task.isCancelled else { return }
                    issue = error.localizedDescription
                    label = "Copy Transcript"
                }
            }
    }
}
