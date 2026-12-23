import Foundation

/// Cheap change detection. Never read receipt contents or cache a previous verdict.
struct InstallationStamp: Equatable, Sendable {
    private struct File: Equatable, Sendable {
        let inode: UInt64
        let modified: Date
        let size: UInt64

        init?(_ url: URL) {
            guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
                  let inode = attrs[.systemFileNumber] as? NSNumber,
                  let date = attrs[.modificationDate] as? Date,
                  let size = attrs[.size] as? NSNumber else { return nil }
            self.inode = inode.uint64Value
            modified = date
            self.size = size.uint64Value
        }
    }

    let path: String
    private let files: [File?]

    init(_ app: URL) {
        path = app.path
        let contents = app.appendingPathComponent("Contents")
        files = ["Info.plist", "_MASReceipt/receipt", "MacOS/WeChat", "Resources/wechat.dylib"]
            .map { File(contents.appendingPathComponent($0)) }
    }
}
