import AppKit
@main struct Smoke {
    static func main() async throws {
        precondition(Video("youtu.be/abc")?.source == "YouTube")
        precondition(Video("https://youtube.com.example.org/")?.source != "YouTube")
        precondition(Video("file:///tmp/a") == nil)
        let port = ProcessInfo.processInfo.environment["TEST_PORT"] ?? "18296"
        let host = "http://127.0.0.1:" + port
        let folder = URL.temporaryDirectory.appending(path: "Downstream-tests-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let video = Video(host + "/index.m3u8")!
        let address = host + "/sound.mp4"
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        board.setString("Page title", forType: .string)
        board.setString(address, forType: .URL)
        precondition(LinkInput.paste(board) == address)
        let safari = NSItemProvider(object: URL(string: address)! as NSURL)
        safari.registerObject("Page title" as NSString, visibility: .all)
        var dropped = ""
        precondition(LinkInput.drop([safari, NSItemProvider(object: host as NSString)]) { dropped = $0 })
        for _ in 0..<100 where dropped.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        precondition(dropped == address + "\n" + host)

        let audio = DownloadWorker(partition: nil, mode: .audio)
        let audioPath = folder.appending(path: "audio").path
        await audio.run(Video(address)!, folder: audioPath, quality: 720, preview: false)
        guard let mp3 = audio.output else { fatalError(audio.failure) }
        let filesSaved = try FileManager.default.contentsOfDirectory(atPath: audioPath)
        precondition(mp3.pathExtension == "mp3" && filesSaved == [mp3.lastPathComponent])
        let probe = Process()
        probe.executableURL = URL(filePath: "/usr/bin/env")
        probe.arguments = ["ffprobe", "-v", "error", "-show_entries", "stream=codec_name", "-of", "csv=p=0", mp3.path]
        let streams = Pipe()
        probe.standardOutput = streams
        try probe.run()
        probe.waitUntilExit()
        precondition(probe.terminationStatus == 0 && streams.fileHandleForReading.readDataToEndOfFile() == Data("mp3\n".utf8))

        let track = #"[{"ext":"vtt","url":"https://example.org/text.vtt"}]"#
        let meta = #"{"automatic_captions":{"en":\#(track)},"subtitles":{"hi":\#(track)}}"#
        precondition(Caption.select(meta)?.label == "English · Auto")
        precondition(Caption.select(meta.replacingOccurrences(of: "hi", with: "en-US"))?.label == "English")
        precondition(Caption.select(#"{"subtitles":{"mr":\#(track)}}"#)?.label == "Marathi")
        precondition(Caption.select(#"{"subtitles":{"fr":\#(track)}}"#) == nil)
        let limited = Caption(language: "English", automatic: true, url: URL(string: host + "/limited.vtt")!)
        do {
            _ = try await limited.text()
            fatalError("Expected a caption rate limit")
        } catch Caption.FetchError.limited {}
        let captioned = Video(host + "/captioned.m3u8")!
        let preview = DownloadWorker(partition: nil, mode: .video)
        await preview.run(captioned, folder: "", quality: 0, preview: true)
        precondition(preview.caption?.label == "Hindi")
        for mode in [OutputMode.transcript, .both] {
            let worker = DownloadWorker(partition: nil, mode: mode)
            let path = folder.appending(path: mode.rawValue).path
            await worker.run(captioned, folder: path, quality: 360, preview: false)
            guard let file = worker.transcript else { fatalError(worker.failure + worker.captionStatus) }
            let text = try String(contentsOf: file, encoding: .utf8)
            precondition(text == "नमस्ते\nA & B" && worker.caption?.language == "Hindi")
            let names = try FileManager.default.contentsOfDirectory(atPath: path)
            precondition(names.count == (mode == .both ? 2 : 1))
            let missing = DownloadWorker(partition: nil, mode: mode)
            await missing.run(video, folder: path, quality: 360, preview: false)
            precondition(missing.captionStatus == "No caption" && (missing.output != nil) == (mode == .both))
        }
        let queue = DownloadQueue()
        let draft = Transfer()
        let queueFolder = folder.appending(path: "queue").path
        draft.link = video.url.absoluteString + " " + captioned.url.absoluteString
        queue.enqueue(draft, folder: queueFolder, quality: 0, mode: .transcript)
        draft.link = captioned.url.absoluteString
        queue.enqueue(draft, folder: queueFolder, quality: 360, mode: .both)
        precondition(draft.link.isEmpty && queue.waiting.count == 2)
        while queue.active != nil { try await Task.sleep(for: .milliseconds(100)) }
        precondition(queue.finished.map(\.mode) == [.both, .transcript, .transcript])
        precondition(queue.finished.last?.status == "No caption")
        precondition(queue.finished.compactMap(\.transcript).count == 2)
        precondition(queue.finished.first?.saved?.pathExtension == "mp4")
        for quality in [-1, 360, 0, 144, 480] {
            let job = Downloader()
            let args = video.arguments(folder: folder.appending(path: "single").path, quality: quality, preview: quality == -1)
            var file = "", title = ""
            for await line in try job.lines(args) {
                print(line)
                if line.hasPrefix("FILE:") { file = String(line.dropFirst(5)) }
                if line.hasPrefix("TITLE:") { title = line }
            }
            guard job.succeeded else { throw CocoaError(.fileReadUnknown) }
            if quality == -1 { precondition(!title.isEmpty) }
            if quality >= 0 {
                precondition(file.contains(quality != 0 ? "640x360" : "1280x720"))
                precondition(FileManager.default.fileExists(atPath: file))
            }
        }
        let playlist = Video(host + "/list.xml")!
        precondition(Video("https://www.youtube.com/playlist?list=PLtest")!.isPlaylist)
        precondition(Video("youtu.be/abc?list=PLtest")?.isPlaylist == true)
        let job = Downloader()
        var args = playlist.arguments(folder: folder.appending(path: "playlist").path, quality: 144, preview: false)
        if let flag = args.firstIndex(of: "--no-playlist") { args[flag] = "--yes-playlist" }
        if let flag = args.firstIndex(of: "--playlist-items") { args.removeSubrange(flag...flag + 1) }
        if let template = args.firstIndex(of: "-o") {
            args[template + 1] = "%(playlist_title)s/%(playlist_index)03d - %(title)s [%(resolution)s].%(ext)s"
        }
        args.insert(contentsOf: ["--no-quiet", "--print", "before_dl:SIZE:%(resolution)s"], at: 0)
        var report = PlaylistReport()
        var files = [String]()
        for await line in try job.lines(args) {
            print(line)
            _ = report.consume(line)
            if line.hasPrefix("FILE:") { files.append(String(line.dropFirst(5))) }
        }
        report.finish()
        precondition(report.entries.map(\.id) == [1, 2, 3])
        precondition(report.entries.compactMap(\.file).count == 2)
        precondition(report.entries[1].details.contains("404"))
        precondition(Video("pin.it/abc")?.source == "Pinterest")
        guard files.count == 2, files[0].contains("/My List/001 - "), files[1].contains("/My List/003 - "),
              files.allSatisfy({ FileManager.default.fileExists(atPath: $0) }) else {
            throw CocoaError(.fileReadUnknown)
        }
    }
}
