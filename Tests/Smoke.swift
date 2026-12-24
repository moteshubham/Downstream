import Foundation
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
