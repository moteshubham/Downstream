import Foundation
import Darwin

struct DownloadDestination {
    let folder: URL
    let staging: URL

    init(folder: String) throws {
        self.folder = URL(filePath: folder).standardizedFileURL
        staging = self.folder.appending(path: ".downstream-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
    }

    func save(_ path: String) throws -> URL {
        let source = URL(filePath: path).standardizedFileURL
        let prefix = staging.path + "/"
        guard source.path.hasPrefix(prefix) else { throw CocoaError(.fileWriteInvalidFileName) }
        let target = folder.appending(path: String(source.path.dropFirst(prefix.count)))
        let parent = target.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        let stem = target.deletingPathExtension().lastPathComponent
        var number = 1
        while true {
            let candidate = number == 1 ? target :
                parent.appending(path: "\(stem) (\(number))").appendingPathExtension(target.pathExtension)
            if renamex_np(source.path, candidate.path, UInt32(RENAME_EXCL)) == 0 { return candidate }
            let code = errno
            guard code == EEXIST || code == ENOTEMPTY else {
                throw NSError(domain: NSPOSIXErrorDomain, code: Int(code))
            }
            number += 1
        }
    }
}
