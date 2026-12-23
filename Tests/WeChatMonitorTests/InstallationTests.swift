import XCTest
@testable import WeChatMonitor

final class InstallationTests: XCTestCase {
    func testUnlistedStoreBuildAndShareableSummary() throws {
        let data = Data("""
        {
            "build":"270627", "full_version":"4.2.1.35", "install_channel":"appStore",
            "host_arch":"arm64", "config_known":false, "arch_supported":false,
            "overall":"unsupportedBuild", "compatibility":"unknownBuild",
            "app_path":"/Users/example/WeChat.app", "signature":"PRIVATE", "model":"Mac14,12",
            "entitlements_ok":true, "entitlement_key_count":10, "running":true,
            "sip":"enabled", "writable":false, "anti_revoke_silent":"patched"
        }
        """.utf8)
        let status = try Snapshot(data).status
        XCTAssertEqual(status.summary.title, "构建号未收录")
        XCTAssertTrue(status.summary.detail.contains("270627"))
        XCTAssertTrue(status.summary.detail.contains("App Store"))
        XCTAssertEqual(status.featureState(status.antiRevokeSilent), "未检测")
        let summary = status.supportSummary
        for value in ["4.2.1.35", "270627", "arm64", "App Store"] {
            XCTAssertTrue(summary.contains(value))
        }
        for value in ["PRIVATE", "/Users/", "Mac14,12", "已启用"] {
            XCTAssertFalse(summary.contains(value))
        }
    }

    func testUpdateOnlyDoesNotClaimAntiRecall() throws {
        let data = Data("""
        {
            "build":"270692", "full_version":"4.2.1.100", "install_channel":"direct",
            "host_arch":"arm64", "config_known":true, "arch_supported":true,
            "overall":"partial", "compatibility":"matched", "signature":"sample",
            "entitlements_ok":true, "entitlement_key_count":17, "running":false,
            "sip":"enabled", "writable":true, "anti_revoke_silent":"pristine", "update_block":"patched"
        }
        """.utf8)
        let status = try Snapshot(data).status
        XCTAssertEqual(status.summary.title, "仅检测到更新拦截")
        XCTAssertEqual(status.featureState(status.antiRevokeSilent), "未检测到修改")
        XCTAssertEqual(status.featureState(status.updateBlock), "检测到修改")
    }

    func testChangeDetectionOnReplacementAndChannelChange() throws {
        let app = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".app")
        let contents = app.appendingPathComponent("Contents")
        let receipt = contents.appendingPathComponent("_MASReceipt/receipt")
        try FileManager.default.createDirectory(at: receipt.deletingLastPathComponent(), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: app) }
        let info = contents.appendingPathComponent("Info.plist")
        let missing = InstallationStamp(app)
        try Data("270604".utf8).write(to: info, options: .atomic)
        let first = InstallationStamp(app)
        XCTAssertNotEqual(missing, first)
        XCTAssertEqual(first, InstallationStamp(app))
        try Data("270692".utf8).write(to: info, options: .atomic)
        let second = InstallationStamp(app)
        XCTAssertNotEqual(first, second)
        try Data().write(to: receipt)
        XCTAssertNotEqual(second, InstallationStamp(app))
    }
}
