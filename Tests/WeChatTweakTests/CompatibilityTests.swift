import XCTest
@testable import WeChatTweak

final class CompatibilityTests: XCTestCase {
    private func configs() throws -> [Config] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("config.json")
        return try JSONDecoder().decode([Config].self, from: Data(contentsOf: url))
    }

    func testUnlistedStoreBuildCannotBorrowWebsiteConfiguration() throws {
        for row in try configs().filter({ $0.release?.hasPrefix("4.2.1.") == true && $0.channel == "direct" }) {
            XCTAssertEqual(Doctor.Compatibility.check(build: "270627", config: row, release: "4.2.1.35",
                                                      channel: "appStore", arch: .arm64), .unknownBuild)
        }
    }

    func testExactBuildStillRequiresChannelVersionAndArchitecture() throws {
        let config = try XCTUnwrap(configs().first { $0.version == "270692" })
        func check(_ release: String, _ channel: String, _ arch: Config.Arch = .arm64) -> Doctor.Compatibility {
            Doctor.Compatibility.check(build: config.version, config: config, release: release, channel: channel, arch: arch)
        }
        XCTAssertEqual(check("4.2.1.100", "direct"), .matched)
        XCTAssertEqual(check("4.2.1", "direct"), .matched)
        XCTAssertEqual(check("4.2.1.100", "appStore"), .channelMismatch)
        XCTAssertEqual(check("4.2.1.10", "direct"), .versionMismatch)
        XCTAssertEqual(check("4.2.1.100", "direct", .x86_64), .unsupportedArch)
        XCTAssertEqual(Doctor.Compatibility.check(build: nil, config: nil, release: nil, channel: "direct",
                                                  arch: .arm64), .missingBuild)
    }

    func testRecordedAppStoreAndLegacyBuilds() throws {
        let rows = try configs()
        let store = try XCTUnwrap(rows.first { $0.version == "270115" })
        XCTAssertEqual(Doctor.Compatibility.check(build: "270115", config: store, release: "4.1.15.35",
                                                  channel: "appStore", arch: .arm64), .matched)
        XCTAssertEqual(Doctor.Compatibility.check(build: "270115", config: store, release: "4.1.15.35",
                                                  channel: "direct", arch: .arm64), .channelMismatch)
        let legacy = try XCTUnwrap(rows.first { $0.version == "32281" })
        XCTAssertEqual(Doctor.Compatibility.check(build: "32281", config: legacy, release: "4.1.5.26",
                                                  channel: "direct", arch: .arm64), .versionMismatch)
    }

    @MainActor
    func testStoreReceiptAndUnlistedBuildInReport() async throws {
        let app = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".app")
        let contents = app.appendingPathComponent("Contents")
        let receipt = contents.appendingPathComponent("_MASReceipt/receipt")
        try FileManager.default.createDirectory(at: receipt.deletingLastPathComponent(), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: app) }
        let info = ["CFBundleIdentifier": "com.tencent.xinWeChat", "CFBundleVersion": "270627",
                    "CFBundleShortVersionString": "4.2.1", "WeChatBundleVersion": "4.2.1.35"]
        try PropertyListEncoder().encode(info).write(to: contents.appendingPathComponent("Info.plist"))
        try Data().write(to: receipt)
        let report = try await Doctor.run(app: app, configs: configs().filter { $0.version != "270627" }, hostArch: .arm64)
        XCTAssertEqual(report.status.installChannel, "appStore")
        XCTAssertEqual(report.status.compatibility, .unknownBuild)
        XCTAssertFalse(report.status.configKnown)
        XCTAssertFalse(report.status.archSupported)
        XCTAssertTrue(report.status.availableVariants.isEmpty)
        XCTAssertNil(report.status.antiRevokeSilent)
        XCTAssertNil(report.status.nextCommand)
        XCTAssertFalse(report.text.contains("--append"))
    }
}
