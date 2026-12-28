import Foundation

struct PlaylistReport {
    struct Entry: Identifiable {
        let id: Int
        var title: String
        var file: URL?
        var transcript: URL?
        var captionStatus = ""
        var details = ""
        var resolution = ""
        var existing = false
    }

    let partition: Int?

    init(partition: Int? = nil) {
        self.partition = partition
    }

    var entries: [Entry] = []
    var total = 0
    private var current: Entry?

    mutating func consume(_ line: String) -> String? {
        if line.hasPrefix("[youtube:tab] Playlist "), let number = line.components(separatedBy: " of ").last {
            total = Int(number) ?? total
        }
        let marker = "[download] Downloading item "
        if line.hasPrefix(marker) {
            let parts = line.dropFirst(marker.count).split(separator: " ")
            guard let first = parts.first, let ordinal = Int(first) else { return nil }
            finish()
            let index = partition.map { $0 + (ordinal - 1) * 2 } ?? ordinal
            if partition == nil { total = Int(parts.last ?? "") ?? total }
            current = Entry(id: index, title: "")
            return total > 0 ? "Video \(index) of \(total)" : "Video \(index)"
        }
        if line.hasPrefix("TITLE:") { current?.title = String(line.dropFirst(6)) }
        if line.hasPrefix("SIZE:") { current?.resolution = String(line.dropFirst(5)) }
        if line.hasPrefix("[download]"), line.contains("has already been downloaded") { current?.existing = true }
        if line.hasPrefix("ERROR:") {
            current?.details = String(line.dropFirst(7))
            if current?.title.isEmpty == true, line.hasPrefix("ERROR: [youtube] "),
               let identifier = line.dropFirst("ERROR: [youtube] ".count).split(separator: ":").first {
                current?.title = String(identifier)
            }
        }
        if line.hasPrefix("FILE:") {
            current?.file = URL(filePath: String(line.dropFirst(5)))
        }
        return nil
    }

    mutating func recordCaption(_ url: URL?, status: String, only: Bool) {
        current?.transcript = url
        current?.captionStatus = status
        if only {
            current?.file = url
            current?.resolution = "TXT"
        }
    }

    mutating func finish() {
        guard let entry = current else { return }
        entries.append(entry)
        current = nil
    }
}
