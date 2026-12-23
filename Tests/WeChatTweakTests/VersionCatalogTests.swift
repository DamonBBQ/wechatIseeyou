import XCTest
@testable import WeChatTweak

final class VersionCatalogTests: XCTestCase {
    private func fixture() throws -> [Config] {
        let arm = try Config.Entry(arch: .arm64, addr: 0, asmHex: "01", expectedHex: [])
        let intel = try Config.Entry(arch: .x86_64, addr: 0, asmHex: "02", expectedHex: [])
        return [Config(version: "123", targets: [
            .init(identifier: "shared", entries: [intel, arm, arm], binary: nil),
            .init(identifier: "extra", entries: [arm], binary: nil)
        ])]
    }

    func testGroupingAndDeduplication() throws {
        let catalog = VersionCatalog(try fixture())
        XCTAssertEqual(catalog.rows, [
            .init(build: "123", arch: "arm64", targets: ["extra", "shared"]),
            .init(build: "123", arch: "x86_64", targets: ["shared"])
        ])
        let data = try JSONEncoder().encode(catalog)
        XCTAssertEqual(try JSONDecoder().decode(VersionCatalog.self, from: data), catalog)
    }

    func testReleaseFilterDoesNotSubstituteForBuildOrArchitecture() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("config.json")
        let configs = try JSONDecoder().decode([Config].self, from: Data(contentsOf: url))
        let rows = VersionCatalog(configs, arch: .arm64, release: "4.2.1").rows
        XCTAssertEqual(rows.first(where: { $0.build == "270604" })?.release, "4.2.1.12")
        XCTAssertFalse(rows.contains(where: { $0.build == "270416" }))
        XCTAssertTrue(VersionCatalog(configs, build: "270604", arch: .x86_64, release: "4.2.1").rows.isEmpty)
        XCTAssertTrue(VersionCatalog(configs, build: "270604", release: "4.2.1.1").rows.isEmpty)
    }

    func testExactFilters() throws {
        let configs = try fixture()
        XCTAssertTrue(VersionCatalog(configs, build: "12").rows.isEmpty)
        XCTAssertEqual(VersionCatalog(configs, build: "123", arch: .x86_64).rows,
                       [.init(build: "123", arch: "x86_64", targets: ["shared"])])
    }
}
