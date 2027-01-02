import Foundation

enum OutputMode: String, CaseIterable {
    case video = "Video"
    case audio = "Audio (MP3)"
    case transcript = "Transcript (.txt)"
    case both = "Video + Transcript"
}

struct Caption: Sendable {
    let language: String
    let automatic: Bool
    let url: URL

    var label: String { language + (automatic ? " · Auto" : "") }

    private struct Track: Decodable {
        let ext: String?
        let url: String?
    }
    private struct Metadata: Decodable {
        let subtitles: [String: [Track]]?
        let automatic_captions: [String: [Track]]?
    }

    static func select(_ json: String) -> Caption? {
        guard let info = try? JSONDecoder().decode(Metadata.self, from: Data(json.utf8)) else { return nil }
        for (code, name) in [("en", "English"), ("hi", "Hindi"), ("mr", "Marathi")] {
            for (automatic, tracks) in [(false, info.subtitles), (true, info.automatic_captions)] {
                guard let tracks else { continue }
                let variants = tracks.keys.filter { $0.lowercased().hasPrefix(code + "-") }.sorted()
                for key in [code + "-orig", code] + variants {
                    for track in tracks[key] ?? [] where track.ext == "vtt" || track.ext == "srt" {
                        guard let raw = track.url, let url = URL(string: raw),
                              ["https", "http"].contains(url.scheme), url.host != nil else { continue }
                        return Caption(language: name, automatic: automatic, url: url)
                    }
                }
            }
        }
        return nil
    }

    enum FetchError: LocalizedError {
        case limited, unavailable
        var errorDescription: String? {
            switch self {
            case .limited: "The site is limiting caption requests. Try again later."
            case .unavailable: "Couldn’t load the transcript. Try pasting the link again."
            }
        }
    }

    func text() async throws -> String {
        let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 20))
        if (response as? HTTPURLResponse)?.statusCode == 429 { throw FetchError.limited }
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw FetchError.unavailable
        }
        try Task.checkCancellation()
        let text = Self.clean(String(decoding: data, as: UTF8.self))
        guard !text.isEmpty else { throw FetchError.unavailable }
        return text
    }

    // YouTube's rolling cues often repeat the last line of the previous cue.
    static func clean(_ captions: String) -> String {
        var lines: [String] = []
        var inCue = false
        for raw in captions.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { inCue = false; continue }
            if line.contains(" --> ") { inCue = true; continue }
            guard inCue else { continue }
            let plain = line.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                .replacingOccurrences(of: "&nbsp;", with: " ")
                .replacingOccurrences(of: "&lt;", with: "<")
                .replacingOccurrences(of: "&gt;", with: ">")
                .replacingOccurrences(of: "&quot;", with: "\"")
                .replacingOccurrences(of: "&#39;", with: "'")
                .replacingOccurrences(of: "&amp;", with: "&")
                .split(whereSeparator: \.isWhitespace).joined(separator: " ")
            if !plain.isEmpty && plain != lines.last { lines.append(plain) }
        }
        return lines.joined(separator: "\n")
    }
}
