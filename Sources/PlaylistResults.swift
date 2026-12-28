import SwiftUI

struct PlaylistResults: View {
    let entries: [PlaylistReport.Entry]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(entries) { entry in
                    HStack(alignment: .top) {
                        Text("#\(entry.id)").monospacedDigit().foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entry.title.isEmpty ? "Title unavailable" : entry.title)
                                .fontWeight(.medium).lineLimit(2).textSelection(.enabled)
                            if let file = entry.file {
                                let state = entry.existing ? "Already saved" : "Saved"
                                Button("\(state) · \(entry.resolution)") {
                                    NSWorkspace.shared.activateFileViewerSelecting([file])
                                }.buttonStyle(.link).help(file.path)
                                if !entry.captionStatus.isEmpty {
                                    Text(entry.captionStatus).font(.caption).foregroundStyle(.secondary)
                                }
                            } else if !entry.captionStatus.isEmpty {
                                Text("Skipped · " + entry.captionStatus).foregroundStyle(.orange)
                            } else {
                                Text("Skipped · " + DownloadIssue.explain(entry.details))
                                    .foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                                if !entry.details.isEmpty {
                                    DisclosureGroup("Details") {
                                        Text(entry.details).font(.caption).textSelection(.enabled)
                                    }
                                }
                            }
                        }
                        Spacer()
                        if let file = entry.transcript { CopyTranscript(file: file) }
                    }
                    Divider()
                }
            }.padding(.trailing, 10)
        }.frame(height: 175)
    }
}
