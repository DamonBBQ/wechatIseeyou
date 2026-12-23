import XCTest
@testable import WeChatMonitor

final class DiagnosticsTests: XCTestCase {
    private let report = """
    {
      "build":"32281","short_version":"4.1.5","full_version":"4.1.5.26",
      "host_arch":"arm64","config_known":true,"config_uses_dylib":false,
      "arch_supported":true,"overall":"brokenBundle","entitlements_ok":false,
      "entitlement_key_count":0,"running":true,"writable":false,"signature":"ad-hoc",
      "install_channel":"direct","sip":"enabled","anti_revoke_keeptip":"pristine",
      "next_command":"ignored by UI"
    }
    """

    func testLegacyRecordAndNewVersionAreFlaggedWithoutReplacingVerdict() throws {
        let data = Data(report.utf8)
        let snapshot = try Snapshot(data)
        XCTAssertEqual(snapshot.json, data)
        XCTAssertEqual(snapshot.status.version, "4.1.5.26")
        XCTAssertEqual(snapshot.status.match, "versionMismatch")
        XCTAssertEqual(snapshot.status.summary.title, "签名授权需检查")
        XCTAssertEqual(snapshot.status.antiRevokeKeeptip, "pristine")
        XCTAssertNil(snapshot.status.antiRevokeSilent)
    }

    func testUnknownBuildDoesNotClaimCoverage() throws {
        let unknown = report.replacingOccurrences(of: "\"config_known\":true", with: "\"config_known\":false")
        let status = try Snapshot(Data(unknown.utf8)).status
        XCTAssertEqual(status.match, "unknownBuild")
        XCTAssertEqual(status.coverage, "构建号未收录")
        XCTAssertThrowsError(try Snapshot(Data("{}".utf8)))
    }

    func testFiltersAndLegacyTargets() throws {
        let data = Data("""
        {"rows":[
          {"build":"32281","arch":"arm64","targets":["startUpdater","checkForUpdates","multiInstance"]},
          {"build":"270390","arch":"x86_64","targets":["revoke-keeptip"]}]}
        """.utf8)
        let catalog = try JSONDecoder().decode(Catalog.self, from: data)
        XCTAssertEqual(catalog.filter(" 322 ", arch: "").first?.features, ["更新拦截", "多开"])
        XCTAssertTrue(catalog.filter("322", arch: "x86_64").isEmpty)
        XCTAssertEqual(catalog.filter("", arch: "x86_64").first?.features, ["留提示防撤回"])
    }

    func testReleaseFilteringUsesComponentBoundariesAndArchitecture() throws {
        let catalog = try JSONDecoder().decode(Catalog.self, from: Data("""
        {"rows":[
          {"build":"270604","release":"4.2.1.12","arch":"arm64","targets":["revoke"]},
          {"build":"other","release":"4.2.10.2","arch":"arm64","targets":[]},
          {"build":"older","arch":"arm64","targets":[]}]}
        """.utf8))
        XCTAssertEqual(catalog.filter(" 4.2.1 ", arch: "").map(\.build), ["270604"])
        XCTAssertEqual(catalog.filter("4.2.1.12", arch: "arm64").count, 1)
        XCTAssertTrue(catalog.filter("4.2.1", arch: "x86_64").isEmpty)
        XCTAssertEqual(catalog.filter("older", arch: "").count, 1)
    }

    func testMissingAndUnknownStatesRemainDistinct() {
        XCTAssertEqual(Diagnosis.state(nil), "无配置")
        XCTAssertEqual(Diagnosis.state("notApplicable"), "不适用")
        XCTAssertEqual(Diagnosis.state("future"), "待确认")
    }
}
