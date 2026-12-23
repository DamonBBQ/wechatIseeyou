import SwiftUI

private extension View {
    func card() -> some View {
        self.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.panel, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.07)))
    }
}

private struct Field: View {
    let name, value: String
    init(_ name: String, _ value: String) {
        self.name = name
        self.value = value
    }
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(name).foregroundColor(.secondary).fixedSize()
            Spacer(minLength: 14)
            Text(value).fontWeight(.medium).multilineTextAlignment(.trailing).textSelection(.enabled)
        }
    }
}

private struct SectionTitle: View {
    let name, icon: String
    init(_ name: String, _ icon: String) {
        self.name = name
        self.icon = icon
    }
    var body: some View {
        HStack {
            Image(systemName: icon).foregroundColor(.sea)
            Text(name).font(.headline)
        }.padding(.bottom, 3)
    }
}

struct Overview: View {
    @ObservedObject var monitor: Monitor
    let status: Diagnosis

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 16) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: monitor.app.path))
                    .resizable().frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 7) {
                    Text("微信  " + status.version).font(.system(size: 19, weight: .semibold))
                    let channel = status.source
                    Text("构建号 \(status.build ?? "未知")   ·   \(status.hostArch)   ·   \(channel)")
                        .foregroundColor(.secondary).textSelection(.enabled)
                }
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(status.running ? Color.sea : .secondary).frame(width: 7, height: 7)
                    Text(status.running ? "运行中" : "未运行")
                }
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Color.sea.opacity(0.09), in: Capsule())
            }.card()
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 15) {
                    SectionTitle("版本兼容性", "square.stack.3d.up")
                    Field("配置匹配", status.coverage)
                    Field("安装来源", status.source)
                    Field("架构", status.hostArch)
                    Button(status.configKnown ? "查看此构建号的配置 →" : "查看同系列版本 →") {
                        monitor.search = status.configKnown ? status.build ?? "" : status.shortVersion ?? status.version
                        monitor.arch = ""
                        monitor.page = .catalog
                    }.buttonStyle(.link)
                }.card()
                VStack(alignment: .leading, spacing: 15) {
                    SectionTitle("功能状态", "switch.2")
                    Field("静默防撤回", status.featureState(status.antiRevokeSilent))
                    Field("留提示防撤回", status.featureState(status.antiRevokeKeeptip))
                    Field("自动更新拦截", status.featureState(status.updateBlock))
                    Text("只读检查，不会自动开启功能").font(.callout).foregroundColor(.secondary)
                }.card()
            }
            if status.readOnlyVolume {
                Label("正在检查只读卷中的微信副本。此报告不代表「应用程序」中的微信。", systemImage: "externaldrive")
                    .font(.callout).foregroundColor(.secondary)
            }
            if !status.canInspect && status.overall == "brokenBundle" {
                Label(status.explanation, systemImage: "exclamationmark.triangle")
                    .font(.callout).fixedSize(horizontal: false, vertical: true).foregroundColor(.secondary)
            }
            HStack(alignment: .top, spacing: 14) {
                let warning = !status.canInspect || ["brokenBundle", "mixed", "unsupportedBuild"].contains(status.overall)
                Image(systemName: warning ? "exclamationmark.triangle.fill" : "waveform.path.ecg")
                    .font(.title2).foregroundColor(warning ? .orange : .sea)
                VStack(alignment: .leading, spacing: 7) {
                    Text(status.summary.title).font(.headline)
                    Text(status.summary.detail).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Button("查看报告") { monitor.page = .report }.buttonStyle(.bordered)
            }.card()
        }
    }
}

struct CatalogView: View {
    @ObservedObject var monitor: Monitor

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                    TextField("搜索微信版本或构建号，如 4.2.1", text: $monitor.search).textFieldStyle(.plain)
                    if !monitor.search.isEmpty {
                        Button { monitor.search = "" } label: { Image(systemName: "xmark.circle.fill") }
                            .buttonStyle(.plain).accessibilityLabel("清除搜索")
                    }
                }.padding(8).background(Color.panel, in: RoundedRectangle(cornerRadius: 8))
                Picker("架构", selection: $monitor.arch) {
                    Text("全部").tag("")
                    Text("arm64").tag("arm64")
                    Text("x86_64").tag("x86_64")
                }.labelsHidden().pickerStyle(.segmented).frame(width: 245)
            }
            if let catalog = monitor.catalog {
                let rows = catalog.filter(monitor.search, arch: monitor.arch)
                if let current = monitor.snapshot?.status, !current.canInspect {
                    Label(current.explanation, systemImage: "info.circle")
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                }
                Text("共 \(rows.count) 条配置  ·  每行对应一个构建号和架构，仅代表配置库收录情况。")
                    .font(.callout).foregroundColor(.secondary)
                VStack(spacing: 0) {
                    HStack {
                        Text("版本 / 构建号").frame(width: 120, alignment: .leading)
                        Text("架构 / 来源").frame(width: 90, alignment: .leading)
                        Text("已收录功能")
                        Spacer()
                    }.foregroundColor(.secondary).padding(14)
                    Divider()
                    if rows.isEmpty {
                        Spacer()
                        Text("没有匹配的配置").foregroundColor(.secondary)
                        if monitor.search.contains(".") {
                            Text("部分旧版记录只有构建号，可尝试按构建号查询。")
                                .font(.callout).foregroundColor(.secondary)
                        }
                        Button("清除筛选") { monitor.search = ""; monitor.arch = "" }.padding()
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(rows.indices, id: \.self) { i in
                                    let row = rows[i]
                                    let current = monitor.snapshot?.status.canInspect == true
                                        && row.build == monitor.snapshot?.status.build
                                        && row.arch == monitor.snapshot?.status.hostArch
                                    HStack {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                if let release = row.release {
                                                    Text(release).fontWeight(.medium)
                                                }
                                                Text(row.build).foregroundColor(row.release == nil ? .primary : .secondary)
                                            }.monospacedDigit().textSelection(.enabled)
                                            if current { Text("本机").foregroundColor(.sea).font(.caption) }
                                        }.frame(width: 120, alignment: .leading)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(row.arch)
                                            Text(Diagnosis.channelName(row.channel)).font(.caption).foregroundColor(.secondary)
                                        }.frame(width: 90, alignment: .leading)
                                        Text(row.features.joined(separator: "  ·  ")).help(row.targets.joined(separator: ", "))
                                        Spacer()
                                    }
                                    .padding(14).background(current ? Color.sea.opacity(0.08) : .clear)
                                    Divider()
                                }
                            }
                        }.id(monitor.search + monitor.arch)
                    }
                }.background(Color.panel, in: RoundedRectangle(cornerRadius: 12))
            } else {
                Text(monitor.catalogError ?? "正在读取配置库…").textSelection(.enabled)
                Spacer()
            }
        }
    }
}

struct ReportView: View {
    @ObservedObject var monitor: Monitor
    let snapshot: Snapshot
    @State private var showJSON = false
    var status: Diagnosis { snapshot.status }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(status.summary.title, "waveform.path.ecg")
                Text(status.summary.detail)
                Field("应用路径", monitor.app.path)
                Field("微信版本", status.version + "  (" + (status.build ?? "未知") + ")")
                Field("安装来源", status.source)
                Field("配置匹配", status.coverage)
                if !status.canInspect && status.overall == "brokenBundle" { Text(status.explanation) }
                Field("设备", [status.chip, status.model, status.hostArch].compactMap { $0 }.joined(separator: " · "))
            }.card()
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle("系统与签名", "checkmark.shield")
                Field("系统完整性保护 (SIP)", ["enabled": "已开启", "disabled": "已关闭"][status.sip] ?? "未知")
                Field("签名来源", status.signature.hasPrefix("ad-hoc") ? "临时签名 (ad-hoc)" : status.signature)
                Field("主程序授权", (status.entitlementsOk ? "检查通过" : "未通过或无法读取") + " · \(status.entitlementKeyCount) 项")
                Field("文件写入权限", status.readOnlyVolume ? "只读卷" : (status.writable ? "可写" : "不可写"))
            }.card()
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    DisclosureGroup("原始 JSON", isExpanded: $showJSON) { EmptyView() }.fixedSize()
                    Spacer()
                    Button("复制诊断摘要") {
                        NSPasteboard.general.clearContents()
                        let ok = NSPasteboard.general.setString(status.supportSummary, forType: .string)
                        monitor.notice = ok ? "已复制摘要，未包含路径、设备型号和签名" : "复制失败"
                    }
                    Button("复制 JSON") {
                        NSPasteboard.general.clearContents()
                        let ok = NSPasteboard.general.setString(String(decoding: snapshot.json, as: UTF8.self), forType: .string)
                        monitor.notice = ok ? "已复制到剪贴板" : "复制失败"
                    }
                    Button("导出报告…") { monitor.save(snapshot) }
                }
                Text("报告含本机路径、设备型号和签名信息，分享前请检查。").font(.callout).foregroundColor(.secondary)
                if let notice = monitor.notice { Text(notice).foregroundColor(.sea) }
                if showJSON {
                    Divider()
                    Text(String(decoding: snapshot.json, as: UTF8.self))
                        .font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }.card().disabled(monitor.busy)
        }
    }
}
