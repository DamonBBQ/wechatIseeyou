import Foundation

struct Catalog: Decodable, Sendable {
    struct Row: Decodable, Sendable {
        let build, arch: String
        let targets: [String]
        let release, channel: String?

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
    let compatibility, catalogRelease, catalogChannel: String?
    let configUsesDylib: Bool?
    let writeBlockers: [String]?
    var readOnlyVolume: Bool { writeBlockers?.contains("readOnlyVolume") == true }
    let entitlementKeyCount: Int
    let antiRevokeSilent, antiRevokeKeeptip, updateBlock: String?

    var version: String { fullVersion ?? shortVersion ?? "未知" }

    static func channelName(_ value: String?) -> String {
        switch value {
        case "appStore": return "App Store"
        case "direct": return "独立安装"
        default: return "来源未标注"
        }
    }

    var source: String { Self.channelName(installChannel) }

    // Older JSON reports do not include the compatibility field.
    var match: String {
        if let compatibility { return compatibility }
        guard let build, !build.isEmpty else { return "missingBuild" }
        if !configKnown { return "unknownBuild" }
        if configUsesDylib == false && version.hasPrefix("4.") { return "versionMismatch" }
        return archSupported ? "matched" : "unsupportedArch"
    }

    var canInspect: Bool { match == "matched" && configKnown && archSupported }
    var coverage: String {
        switch match {
        case "missingBuild": return "构建号无法读取"
        case "unknownBuild": return "构建号未收录"
        case "channelMismatch": return "安装来源不匹配"
        case "versionMismatch": return "版本需核对"
        case "unsupportedArch": return "此架构未收录"
        default: return canInspect ? "配置匹配" : "待核对"
        }
    }

    var explanation: String {
        switch match {
        case "missingBuild": return "请重新选择完整的微信应用。"
        case "unknownBuild":
            return "\(source)版 \(version)（\(build ?? "未知")）未收录。即使版本号相同，也不能套用其他构建的配置。"
        case "channelMismatch":
            return "检测到\(source)版，配置来源为\(Self.channelName(catalogChannel))。请核对安装来源。"
        case "versionMismatch":
            return "微信版本为 \(version)，配置对应\(catalogRelease ?? "旧版主程序")。请核对构建号。"
        case "unsupportedArch": return "已收录构建 \(build ?? "未知")，但没有适用于 \(hostArch) 的防撤回配置。"
        default: return "仅检测本地文件状态，实际聊天效果仍需验证。"
        }
    }

    func featureState(_ value: String?) -> String {
        canInspect ? Self.state(value) : "未检测"
    }

    var summary: (title: String, detail: String) {
        if overall == "brokenBundle" {
            return ("签名授权需检查", "未能确认主程序的必要授权。请核对签名和授权项。")
        }
        guard canInspect else { return (coverage, explanation) }
        switch overall {
        case "mixed": return ("文件状态不一致", "部分检查结果与已知状态不符，请核对安装来源与版本。")
        case "protected": return ("检测到两项修改", "已检测到防撤回和更新拦截的文件变更。实际聊天效果仍需验证。")
        case "antiRevokeOnly": return ("检测到防撤回修改", "更新拦截在此版本不适用或无法检测。")
        case "partial":
            if updateBlock == "patched" {
                return ("仅检测到更新拦截", "未检测到防撤回修改。两项功能分别检查。")
            }
            return ("仅检测到防撤回修改", "未检测到更新拦截修改。")
        case "unprotected": return ("未检测到功能修改", "安装本工具不会自动开启防撤回。图形界面仅提供只读检查。")
        default: return ("状态待确认", "请查看原始诊断报告。")
        }
    }

    /// Whitelist only the fields needed for a compatibility report.
    var supportSummary: String {
        [
            "微信 \(version)（\(build ?? "未知")） · \(source) · \(hostArch)",
            "兼容性：\(coverage)",
            "静默：\(featureState(antiRevokeSilent)) · 留提示：\(featureState(antiRevokeKeeptip)) · 更新拦截：\(featureState(updateBlock))",
            "诊断：\(summary.title)"
        ].joined(separator: "\n")
    }

    static func state(_ value: String?) -> String {
        switch value {
        case "patched": return "检测到修改"
        case "pristine": return "未检测到修改"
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
