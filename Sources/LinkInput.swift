import AppKit
import UniformTypeIdentifiers

@MainActor
enum LinkInput {
    static func paste(_ board: NSPasteboard) -> String? {
        let links = board.pasteboardItems?.compactMap { $0.string(forType: .URL) } ?? []
        return links.isEmpty ? board.string(forType: .string) : links.joined(separator: "\n")
    }

    // Safari can supply both the target URL and a text label for one drag.
    static func drop(_ providers: [NSItemProvider], apply: @escaping @MainActor (String) -> Void) -> Bool {
        guard !providers.isEmpty else { return false }
        var links = Array<String?>(repeating: nil, count: providers.count)
        // Start every load during the drop callback while access is granted.
        for (index, provider) in providers.enumerated() {
            let receive: @MainActor @Sendable (String?) -> Void = { link in
                links[index] = link
                let ready = links.compactMap { $0 }
                if ready.count == providers.count { apply(ready.joined(separator: "\n")) }
            }
            if provider.canLoadObject(ofClass: NSURL.self) {
                provider.loadObject(ofClass: NSURL.self) { value, _ in
                    let link = (value as? URL)?.absoluteString
                    Task { @MainActor in receive(link) }
                }
            } else {
                provider.loadObject(ofClass: NSString.self) { value, _ in
                    let text = value as? String
                    Task { @MainActor in receive(text) }
                }
            }
        }
        return true
    }
}
