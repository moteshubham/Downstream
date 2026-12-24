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
        }
        .padding(.top, 4)
    }
}
