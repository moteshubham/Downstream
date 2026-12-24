import SwiftUI

struct ReleaseNotes: View {
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    private static let lines: [String] = {
        guard let url = Bundle.main.url(forResource: "CHANGELOG", withExtension: "md"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return ["Release notes unavailable."]
        }
        return text.split(separator: "\n").dropFirst().map(String.init)
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Self.lines.indices, id: \.self) { index in
                    let line = Self.lines[index]
                    if line.hasPrefix("## ") {
                        Text("Version " + line.dropFirst(3)).font(.title2.bold()).padding(.top, 8)
                    } else {
                        HStack(alignment: .top) {
                            Text("•").foregroundStyle(.blue)
                            Text(line.hasPrefix("- ") ? String(line.dropFirst(2)) : line)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .textSelection(.enabled)
        }
        .frame(width: 460, height: 390)
    }
}
