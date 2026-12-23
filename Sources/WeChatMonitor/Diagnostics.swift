import Foundation

struct Catalog: Decodable, Sendable {
    struct Row: Decodable, Sendable {
        let build, arch: String
        let targets: [String]
        let release: String?

        var features: [String] {
            var labels: [String] = []
            for name in targets {
                let label: String
                switch name {
                case "revoke": label = "静默防撤回"
                case "revoke-keeptip": label = "留提示防撤回"
                case "multiInstance": label = "多开"
                case "update", "startUpdater", "startBackgroundUpdatesCheck", "checkForUpdates",
                     "enableAutoUpdate", "automaticallyDownloadsUpdates", "canCheckForUpdate":
                    label = "更新拦截"
                default: label = name
                }
                if !labels.contains(label) { labels.append(label) }
            }
            return labels
        }
    }
    let rows: [Row]

    func filter(_ query: String, arch: String) -> [Row] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return rows.filter { row in
            guard arch.isEmpty || row.arch == arch else { return false }
            if term.isEmpty || row.build.contains(term) { return true }
            guard let release = row.release else { return false }
            return release == term || release.hasPrefix(term + ".")
        }
    }
}

struct Diagnosis: Decodable, Sendable {
    let overall, hostArch, installChannel, sip, signature: String
    let build, fullVersion, shortVersion, chip, model: String?
    let running, configKnown, archSupported, entitlementsOk, writable: Bool
    let configUsesDylib: Bool?
    let writeBlockers: [String]?
    var readOnlyVolume: Bool { writeBlockers?.contains("readOnlyVolume") == true }
    let entitlementKeyCount: Int
    let antiRevokeSilent, antiRevokeKeeptip, updateBlock: String?

    var version: String { fullVersion ?? shortVersion ?? "未知" }

    // A build number alone can match a legacy record even for a 4.x app.
    var needsVersionCheck: Bool {
        configKnown && configUsesDylib == false && version.hasPrefix("4.")
    }

    var coverage: String {
        if !configKnown { return "构建号未收录" }
        if needsVersionCheck { return "版本需核对" }
        return archSupported ? "已收录此架构" : "此架构未收录"
    }

    var summary: (title: String, detail: String) {
        switch overall {
        case "brokenBundle": return ("签名授权需检查", "未能确认主程序的必要授权。请在诊断报告中核对签名和授权项。")
        case "mixed": return ("文件状态不一致", "部分检查结果与已知状态不符，请核对安装来源与版本。")
        case "unsupportedBuild": return ("配置未覆盖", "当前配置库未覆盖此构建号或架构，无法确认功能状态。")
        case "protected": return ("两项功能已启用", "已检测到防撤回和更新拦截。实际效果仍需在微信中确认。")
        case "antiRevokeOnly": return ("防撤回已启用", "更新拦截在此版本不适用或无法检测。")
        case "partial": return ("部分功能已启用", "防撤回与更新拦截仅有一项启用。")
        case "unprotected": return ("未启用功能", "未检测到已启用的防撤回或更新拦截。")
        default: return ("状态待确认", "请查看原始诊断报告。")
        }
    }

    static func state(_ value: String?) -> String {
        switch value {
        case "patched": return "已启用"
        case "pristine": return "未启用"
        case "notApplicable": return "不适用"
        case "unavailable": return "无法检测"
        case nil: return "无配置"
        default: return "待确认"
        }
    }
}

struct Snapshot: Sendable {
    let status: Diagnosis
    let json: Data
    let date = Date()

    init(_ data: Data) throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        status = try decoder.decode(Diagnosis.self, from: data)
        json = data
    }
}

struct Engine: Sendable {
    let executable, config: URL

    init(bundle: Bundle = .main) {
        let contents = bundle.bundleURL.appendingPathComponent("Contents")
        executable = contents.appendingPathComponent("Helpers/wechattweak")
        config = contents.appendingPathComponent("Resources/config.json")
    }

    enum Issue: LocalizedError {
        case missing, invalid, engine, failed(String)
        var errorDescription: String? {
            switch self {
            case .missing: return "没有找到微信，请选择本机的微信应用。"
            case .invalid: return "所选应用不包含微信主程序，请重新选择 WeChat.app。"
            case .engine: return "缺少内置诊断工具或配置库，请使用 make monitor 重新打包。"
            case .failed(let reason): return "读取失败。\(reason)"
            }
        }
    }

    func catalog() async throws -> Catalog {
        try JSONDecoder().decode(Catalog.self, from: run(["versions", "--json"]))
    }

    func inspect(_ app: URL) async throws -> Snapshot {
        guard FileManager.default.fileExists(atPath: app.path) else { throw Issue.missing }
        guard FileManager.default.isExecutableFile(atPath: app.appendingPathComponent("Contents/MacOS/WeChat").path)
        else { throw Issue.invalid }
        return try Snapshot(run(["doctor", "--json", "--app", app.path]))
    }

    // Only these two read-only operations can be launched. Never evaluate report text.
    private func run(_ arguments: [String]) throws -> Data {
        guard FileManager.default.isExecutableFile(atPath: executable.path),
              FileManager.default.isReadableFile(atPath: config.path) else { throw Issue.engine }
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments + ["--config", config.path]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = output
        try process.run()
        let deadline = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 30, execute: deadline)
        defer { deadline.cancel() }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw Issue.failed(data.isEmpty ? "诊断中断或超时。" : String(decoding: data.prefix(500), as: UTF8.self))
        }
        return data
    }
}
