import Foundation

struct Video: Equatable, Sendable {
    let url: URL
    let source: String

    init?(_ text: String) {
        var link = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !link.contains("://") { link = "https://" + link }
        guard let url = URL(string: link),
              ["http","https"].contains(url.scheme?.lowercased()),
              let host = url.host()?.lowercased(), host.contains(".") || host == "localhost",
              url.user == nil, url.password == nil else { return nil }
        self.url = url
        let sites = ["youtube.com":"YouTube", "youtu.be":"YouTube", "youtube-nocookie.com":"YouTube",
                     "vimeo.com":"Vimeo", "instagram.com":"Instagram", "tiktok.com":"TikTok",
                     "pinterest.com":"Pinterest", "pin.it":"Pinterest", "facebook.com":"Facebook", "x.com":"X"]
        source = sites.first { host == $0.key || host.hasSuffix("." + $0.key) }?.value ?? host
    }

    static let qualities = [0, 2160, 1440, 1080, 720, 480, 360, 240, 144]
    var isPlaylist: Bool {
        guard source == "YouTube" else { return false }
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return url.path == "/playlist" || query.contains { $0.name == "list" && !($0.value ?? "").isEmpty }
    }

    private var listID: String? {
        guard isPlaylist else { return nil }
        return URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "list" }?.value
    }

    // Fixed YouTube playlists have stable positions. Mixes can change between requests.
    var parallelPlaylist: Bool { listID?.hasPrefix("PL") == true }

    func arguments(folder: String, quality: Int, preview: Bool, partition: Int? = nil, mode: OutputMode = .video) -> [String] {
        var args = ["--ignore-config", "--no-colors", "--no-warnings", "--socket-timeout", "20"]
        if isPlaylist {
            args += ["--yes-playlist", "--no-abort-on-error"]
        } else {
            args += ["--no-playlist", "--playlist-items", "1"]
        }
        if (preview && !isPlaylist) || (!preview && (mode == .transcript || mode == .both)) {
            let stage = preview ? "" : "before_dl:"
            // YouTube can return several MB of signed URLs for automatic translations.
            let tracks = #"CAP:{"subtitles":%(subtitles|{})j,"automatic_captions":%(automatic_captions.{en,hi,mr}|{})j}"#
            args += ["--print", stage + tracks]
        }
        if preview {
            if isPlaylist { args += ["--flat-playlist", "--playlist-items", "1"] }
            let title = isPlaylist ? "%(playlist_title,playlist,title)s" : "%(title)s"
            let author = isPlaylist ? "%(playlist_uploader,playlist_channel|)s" : "%(channel,uploader|)s"
            let length = isPlaylist ? "%(playlist_count|)s" : "%(duration_string|)s"
            args += ["--simulate", "--print", "TITLE:" + title, "--retries", "0",
                     "--print", "THUMB:%(thumbnail,thumbnails.-1.url|)s",
                     "--print", "AUTHOR:" + author, "--print", "LENGTH:" + length]
        } else {
            let prefix = isPlaylist ? "%(playlist_title,playlist,playlist_id|Playlist).140B/%(playlist_index)03d - " : ""
            if isPlaylist {
                args += ["--no-quiet", "--print", "before_dl:SIZE:%(resolution)s"]
            }
            args += ["--no-simulate", "--newline", "--progress", "--progress-delta", "0.3",
                     "--progress-template", "download:PROGRESS:%(progress._percent_str)s|%(progress._speed_str)s|%(progress._eta_str)s",
                     "--print", "before_dl:TITLE:%(title)s",
                     "--no-overwrites", "-P", folder]
            if mode == .transcript {
                args += ["--skip-download", "--print", "before_dl:TEXT:%(_filename)j",
                         "-o", prefix + "%(title).150B.%(ext)s"]
            } else if mode == .audio {
                args += ["-f", "ba/b", "--extract-audio", "--audio-format", "mp3", "--audio-quality", "0",
                         "--print", "after_move:FILE:%(filepath)s",
                         "-o", prefix + "%(title).150B.%(ext)s"]
            } else {
                args += ["--print", "after_move:FILE:%(filepath)s",
                         "-o", prefix + "%(title).150B [%(resolution)s].%(ext)s"]
                // A target prefers the highest resolution below it, then the smallest above it.
                let order = quality > 0 ? "res:\(quality)" : "res"
                args += ["-f", "bv*+ba/b/bv", "--merge-output-format", "mp4", "--remux-video", "mp4",
                         "--format-sort-force", "-S", "vcodec:h264,lang,\(order),fps,acodec:aac"]
            }
        }
        if let partition { args += ["--playlist-items", "\(partition)::2"] }
        if parallelPlaylist, let listID, var direct = URLComponents(string: "https://www.youtube.com/playlist") {
            direct.queryItems = [URLQueryItem(name: "list", value: listID)]
            if let link = direct.string { return args + ["--", link] }
        }
        return args + ["--", url.absoluteString]
    }
}
