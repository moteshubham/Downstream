import SwiftUI

// Use the property wrapper because Command Line Tools omit the SwiftUI State macro plugin.
typealias ViewState<Value> = SwiftUI.State<Value>

struct ContentView: View {
    @Environment(\.openWindow) private var openWindow
    @Bindable var model: Transfer
    let queue: DownloadQueue
    @AppStorage("quality") private var quality = 720
    @AppStorage("destination") private var folder = URL.downloadsDirectory.appending(path: "YT-DLP").path
    @ViewState private var mode = OutputMode.video
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 13) {
                Image(systemName: "arrow.down.to.line.compact")
                    .font(.system(size: 26, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(.blue.gradient, in: .rect(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Downstream").font(.title.bold())
                    Text("Save videos, audio, playlists and transcripts").foregroundStyle(.secondary)
                }
                Spacer()
                Button("v" + ReleaseNotes.version) { openWindow(id: "releases") }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("View release notes")
                    .accessibilityLabel("View release notes for version " + ReleaseNotes.version)
            }
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 10) {
                    Image(systemName: "link").foregroundStyle(.secondary)
                    TextField("Paste or drop links", text: $model.link, axis: .vertical)
                        .lineLimit(1...(model.link.contains(where: \.isNewline) ? 3 : 1))
                        .textFieldStyle(.plain).focused($focused)
                        .accessibilityLabel("Video link")
                        .onSubmit(download)
                    if !model.link.isEmpty {
                        Button("Clear link", systemImage: "xmark.circle.fill") { model.link = ""; focused = true }
                            .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
                    }
                    Button("Paste", action: paste)
                }
                .padding(10)
                .background(.background, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(focused ? Color.accentColor : Color.secondary.opacity(0.25)))
                .contentShape(Rectangle())
                .onDrop(of: [.url, .plainText], isTargeted: nil) { providers in
                    LinkInput.drop(providers) { text in
                        model.link = text
                        focused = true
                    }
                }
                if let video = model.video {
                    LinkPreview(video: video, model: model)
                        .id(video.url)
                } else if model.videos.count > 1 {
                    Text("\(model.videos.count) links ready").foregroundStyle(.secondary)
                } else if !model.link.isEmpty {
                    Text("Separate valid video links with spaces or new lines.").foregroundStyle(.secondary)
                }
            }
            VStack(spacing: 13) {
                Picker("Output", selection: $mode) {
                    ForEach(OutputMode.allCases, id: \.self) { Text($0.rawValue) }
                }.pickerStyle(.segmented).labelsHidden()
                if mode == .video || mode == .both {
                    HStack {
                        Label("Quality", systemImage: "slider.horizontal.3")
                        Spacer()
                        Picker("Quality", selection: $quality) {
                            ForEach(Video.qualities, id: \.self) { value in
                                Text(value == 0 ? "Best available" : "Preferred \(value)p").tag(value)
                            }
                        }.labelsHidden().fixedSize()
                            .help("Each video uses the highest quality up to your preference, or the lowest available if all are higher.")
                    }
                    Divider()
                }
                HStack {
                    Label("Save to", systemImage: "folder")
                    Spacer()
                    Button(URL(filePath: folder).lastPathComponent) {
                        let destination = URL(filePath: folder)
                        do {
                            try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
                            NSWorkspace.shared.open(destination)
                        } catch { model.error = error.localizedDescription }
                    }.buttonStyle(.link).lineLimit(1).help(folder)
                    Button("Change…", action: chooseFolder)
                }
            }
            .labelStyle(.titleAndIcon)
            .padding(16)
            .background(.background.opacity(0.7), in: .rect(cornerRadius: 14))
            if !model.error.isEmpty {
                Text(model.error).foregroundStyle(.red).lineLimit(3).help(model.details)
            }
            Button(action: download) {
                Label(buttonTitle, systemImage: queue.active == nil ? "arrow.down.circle.fill" : "plus.circle.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 5)
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
            .keyboardShortcut(.defaultAction).disabled(model.videos.isEmpty)
            if queue.active != nil || !queue.finished.isEmpty {
                QueueView(queue: queue)
            }
        }
        .padding(26).padding(.top, 8).frame(width: 620)
        .onAppear { focused = true }
    }

    private var buttonTitle: String {
        let count = model.videos.count
        if queue.active != nil { return count > 1 ? "Add \(count) to Queue" : "Add to Queue" }
        if mode == .audio {
            if count > 1 { return "Download \(count) as MP3" }
            return model.video?.isPlaylist == true ? "Download Playlist as MP3" : "Download MP3"
        }
        if count > 1 { return "Download \(count) Links" }
        return model.video?.isPlaylist == true ? "Download Playlist" : "Download"
    }

    private func download() {
        queue.enqueue(model, folder: folder, quality: quality, mode: mode)
        focused = true
    }
    private func paste() {
        if let text = LinkInput.paste(.general) { model.link = text }
        focused = true
    }
    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = URL(filePath: folder)
        panel.prompt = "Choose"
        if panel.runModal() == .OK, let url = panel.url { folder = url.path }
    }
}
