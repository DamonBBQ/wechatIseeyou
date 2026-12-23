import SwiftUI
import UniformTypeIdentifiers

@main
struct MonitorApp: App {
    static let displayName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "wechatIseeyou"

    var body: some Scene {
        WindowGroup(MonitorApp.displayName) {
            Dashboard()
                .frame(minWidth: 920, idealWidth: 1010, minHeight: 630, idealHeight: 700)
        }
        .windowStyle(.hiddenTitleBar)
        .commands { CommandGroup(replacing: .newItem) {} }
    }
}

enum Page: String, CaseIterable {
    case overview = "状态概览", catalog = "版本兼容性", report = "诊断报告"

    var symbol: String {
        switch self {
        case .overview: return "square.grid.2x2"
        case .catalog: return "square.stack.3d.up"
        case .report: return "doc.text"
        }
    }
}

@MainActor
final class Monitor: ObservableObject {
    @Published var page = Page.overview
    @Published var app = URL(fileURLWithPath: UserDefaults.standard.string(forKey: "selectedApp") ?? "/Applications/WeChat.app")
    @Published var snapshot: Snapshot?
    @Published var catalog: Catalog?
    @Published var error: String?
    @Published var catalogError: String?
    @Published var busy = false
    @Published var notice: String?
    @Published var search = ""
    @Published var arch = ""
    private let engine = Engine()
    private var lastCheck: InstallationStamp?
    @Published var changeNotice: String?

    func checkForUpdate() async {
        guard !busy, let lastCheck, lastCheck != InstallationStamp(app) else { return }
        await refresh()
    }

    func refresh() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        notice = nil
        error = nil
        changeNotice = nil
        let before = InstallationStamp(app)
        let previous = snapshot?.status
        let changed = lastCheck != nil && lastCheck != before && lastCheck?.path == app.path
        if changed { snapshot = nil }
        lastCheck = before
        if catalog == nil {
            do { catalog = try await engine.catalog() }
            catch { catalogError = error.localizedDescription }
        }
        do {
            let fresh = try await engine.inspect(app)
            guard before == InstallationStamp(app) else {
                snapshot = nil
                error = "检查期间微信文件发生变化，已丢弃旧结果。请稍后重新检查。"
                return
            }
            snapshot = fresh
            if changed {
                if let old = previous?.build, let new = fresh.status.build, old != new {
                    changeNotice = "微信构建号从 \(old) 变为 \(new)，已重新检查兼容性。"
                } else {
                    changeNotice = "检测到微信文件变化，已重新检查兼容性。"
                }
            }
        } catch {
            snapshot = nil
            self.error = error.localizedDescription
        }
    }

    func selectApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "选择微信"
        guard panel.runModal() == .OK, let selected = panel.url else { return }
        snapshot = nil
        app = selected
        Task {
            await refresh()
            if snapshot?.status.readOnlyVolume == false {
                UserDefaults.standard.set(app.path, forKey: "selectedApp")
            }
        }
    }

    func save(_ snapshot: Snapshot) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "\(MonitorApp.displayName)-Doctor.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try snapshot.json.write(to: url, options: .atomic)
            notice = "报告已保存"
        } catch { notice = error.localizedDescription }
    }
}

extension Color {
    static let sea = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.29, green: 0.85, blue: 0.72, alpha: 1)
            : NSColor(red: 0.01, green: 0.44, blue: 0.39, alpha: 1)
    })
    static let panel = Color(nsColor: .controlBackgroundColor)
}

struct Dashboard: View {
    @StateObject private var monitor = Monitor()
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            VStack(spacing: 20) {
                HStack(spacing: 12) {
                    Text(monitor.page.rawValue).font(.system(size: 24, weight: .bold))
                    Spacer()
                    if monitor.busy {
                        ProgressView().controlSize(.small)
                    } else if let time = monitor.snapshot?.date {
                        Text("上次检查  " + time.formatted(date: .omitted, time: .standard))
                            .foregroundColor(.secondary).font(.caption)
                    }
                    Button { Task { await monitor.refresh() } } label: {
                        Label("重新检查", systemImage: "arrow.clockwise")
                    }
                    .keyboardShortcut("r")
                    .disabled(monitor.busy)
                }
                if let changed = monitor.changeNotice {
                    Label(changed, systemImage: "arrow.triangle.2.circlepath")
                        .font(.callout).foregroundColor(.sea)
                }
                if monitor.page == .catalog {
                    CatalogView(monitor: monitor)
                } else if let snapshot = monitor.snapshot {
                    ScrollView {
                        if monitor.page == .overview {
                            Overview(monitor: monitor, status: snapshot.status)
                        } else {
                            ReportView(monitor: monitor, snapshot: snapshot)
                        }
                    }
                } else {
                    Spacer()
                    Image(systemName: "macwindow.badge.plus").font(.system(size: 42)).foregroundColor(.sea)
                    Text(monitor.error ?? "正在读取本机微信信息…").multilineTextAlignment(.center).textSelection(.enabled)
                    if !monitor.busy {
                        Button("选择微信应用…", action: monitor.selectApp).buttonStyle(.borderedProminent)
                        Button("浏览离线兼容性列表") { monitor.page = .catalog }.buttonStyle(.link)
                    }
                    Spacer()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.horizontal, 28).padding(.top, 12).padding(.bottom, 22)
            .background(scheme == .light ? Color(red: 0.957, green: 0.966, blue: 0.976) : Color(nsColor: .windowBackgroundColor))
        }
        .tint(.sea)
        .task {
            await monitor.refresh()
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 30_000_000_000) }
                catch { break }
                if NSApp.isActive { await monitor.checkForUpdate() }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await monitor.checkForUpdate() }
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 42, height: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(MonitorApp.displayName)
                        .font(.system(size: 15, weight: .bold))
                        .lineLimit(1).minimumScaleFactor(0.85)
                    Text("微信诊断").font(.caption).foregroundColor(.secondary)
                }
            }.padding(.bottom, 28)
            ForEach(Page.allCases, id: \.self) { page in
                let selected = monitor.page == page
                Button { monitor.page = page } label: {
                    HStack(spacing: 11) {
                        Image(systemName: page.symbol).frame(width: 20)
                        Text(page.rawValue).fontWeight(selected ? .semibold : .regular)
                        Spacer()
                    }
                    .padding(11)
                    .background(selected ? Color.sea.opacity(0.13) : .clear, in: RoundedRectangle(cornerRadius: 9))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundColor(selected ? .sea : .primary)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            Spacer()
            Text("检查对象").foregroundColor(.secondary).font(.caption)
            Text(monitor.app.lastPathComponent).fontWeight(.medium).lineLimit(1).help(monitor.app.path)
            Button("更换应用…", action: monitor.selectApp).buttonStyle(.link).disabled(monitor.busy)
            Divider().padding(.vertical, 10)
            Label("本地只读检查", systemImage: "lock").foregroundColor(.secondary).font(.caption)
            Text("v" + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Dev"))
                .font(.caption).foregroundColor(.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 24)
        .frame(width: 206)
        .frame(maxHeight: .infinity)
        .background(.regularMaterial)
    }
}
