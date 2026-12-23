import Foundation

struct VersionCatalog: Codable, Equatable {
    struct Row: Codable, Equatable {
        let build: String
        let arch: String
        let targets: [String]
        var release: String?
        var channel: String?
    }

    let rows: [Row]

    init(_ configs: [Config], build: String? = nil, arch: Config.Arch? = nil, release: String? = nil) {
        var result = [Row]()
        for config in configs where build == nil || config.version == build {
            if let release {
                guard let known = config.release, known == release || known.hasPrefix(release + ".") else { continue }
            }
            var groups = [String: Set<String>]()
            for target in config.targets {
                for entry in target.entries where arch == nil || entry.arch == arch {
                    groups[entry.arch.rawValue, default: []].insert(target.identifier)
                }
            }
            for key in groups.keys.sorted() {
                result.append(Row(build: config.version, arch: key,
                                  targets: groups[key, default: []].sorted(), release: config.release, channel: config.channel))
            }
        }
        rows = result
    }
}
