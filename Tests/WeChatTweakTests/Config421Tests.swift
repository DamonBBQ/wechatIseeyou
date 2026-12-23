import XCTest
@testable import WeChatTweak

final class Config421Tests: XCTestCase {
    private func configs() throws -> [Config] {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("config.json")
        return try JSONDecoder().decode([Config].self, from: Data(contentsOf: file))
    }

    func testWebsiteReleasesHaveSeparateAppleSiliconRecords() throws {
        let configs = try configs()
        for (build, release) in [("270604", "4.2.1.12"), ("270692", "4.2.1.100")] {
            let found = configs.filter { $0.version == build }
            XCTAssertEqual(found.count, 1)
            let record = try XCTUnwrap(found.first)
            XCTAssertEqual(record.release, release)
            XCTAssertEqual(record.targets.map(\.identifier), ["revoke", "revoke-keeptip", "update"])
            XCTAssertEqual(record.targets.map { $0.entries.count }, [1, 2, 8])
            XCTAssertTrue(record.targets.allSatisfy { $0.binary == Command.dylibBinary })
            for entry in record.targets.flatMap(\.entries) {
                XCTAssertEqual(entry.arch, .arm64)
                XCTAssertEqual(entry.expected.first?.count, entry.asm.count)
            }
        }
    }

    func testOfficial270692Sample() throws {
        guard let path = ProcessInfo.processInfo.environment["WECHATTWEAK_SAMPLE_270692"] else {
            throw XCTSkip("Set WECHATTWEAK_SAMPLE_270692 to the official 4.2.1.100 WeChat.app")
        }
        let source = URL(fileURLWithPath: path)
        let config = try XCTUnwrap(configs().first { $0.version == "270692" })
        XCTAssertEqual(Command.bundleVersions(app: source).full, config.release)
        let original = source.appendingPathComponent(Command.dylibBinary)
        let entries = config.targets.flatMap(\.entries)
        let before = try Patcher.inspect(binary: original, entries: entries)
        XCTAssertEqual(before.count, 11)
        for item in before { XCTAssertEqual(item.current, item.entry.expected.first) }

        // Only the temporary library copy is written. No launch or signing is required.
        let fm = FileManager.default
        let temp = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let copy = temp.appendingPathComponent(Command.dylibBinary)
        try fm.createDirectory(at: copy.deletingLastPathComponent(), withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: temp) }
        try fm.copyItem(at: original, to: copy)
        for variant in [PatchVariant.silent, .keeptip] {
            for _ in 0..<2 {
                let result = try Command.patchFeatures(app: temp, config: config, variant: variant,
                                                       blockUpdate: true, hostArch: .arm64)
                XCTAssertNotNil(result.applied[.antiRevoke])
                XCTAssertNotNil(result.applied[.updateBlock])
            }
            try Command.restore(app: temp, config: config)
            XCTAssertTrue(fm.contentsEqual(atPath: original.path, andPath: copy.path))
        }
    }
}
