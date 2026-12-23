# 更新记录

## 2.9.0 — 2026-12-23

- 诊断先核对构建号、配置记录的安装来源、微信版本与架构。来源标注来自已有的样本记录，旧记录可能未标注。应用根据 App Store 收据文件是否存在推断来源，不读取收据内容。
- `doctor --json` 增加 `compatibility` 和可选的 `catalog_channel`、`catalog_release`。值为 `matched` 时才检查功能状态；其他结果为 `missingBuild`、`unknownBuild`、`channelMismatch`、`versionMismatch` 或 `unsupportedArch`。
- `versions --details` 和 `versions --json` 增加来源信息。图形界面区分未检测、未检测到修改和检测到修改。文件变化不能证明真实聊天效果。
- 应用回到前台及前台每 30 秒检查安装文件是否发生变化，变更时重新诊断。新增精简诊断摘要，不含路径、设备型号和签名信息。
- 仅使用模拟信息测试 App Store 4.2.1.35（270627）未收录时的提示。未新增该构建的功能配置。

## 2.8.0 — 2026-12-23

- 官网版微信 4.2.1.100（270692）新增 arm64 配置，保留 4.2.1.12（270604）原有记录。未收录 4.2.1 的 Intel 配置。
- 兼容性页可以按微信版本搜索。命令行增加 `versions --release 4.2.1`，`--details` 末列和 JSON 的可选 `release` 字段显示已知版本。构建号仍是配置匹配依据。
- 在只读卷上检查微信时标明副本，不会记住临时路径或生成指向本机微信的操作命令。架构探测受限时参考 Apple 芯片型号。
- 使用原始安装包核对签名、版本、两种防撤回配置及 8 项更新配置。在独立临时库副本上验证重复写入和逐字节还原。未运行微信或进行真实账号测试。
- 复测时可将 `WECHATTWEAK_SAMPLE_270692` 设置为原版 `WeChat.app` 的路径，并运行 `swift test --filter Config421Tests`。

## 2.7.0 — 未发布

- 新增 SwiftUI 应用「wechatIseeyou」，使用 `make monitor` 打包本机架构应用，内置 CLI 和离线配置库。
- 新增状态概览、版本兼容性、诊断报告三个页面，支持更换检查对象、手动刷新、筛选配置及复制或导出 JSON。
- `doctor --json` 对已收录的构建号增加 `config_uses_dylib` 字段，用于提示 4.x 版本命中旧版主程序配置的情况。

## 2.6.0 — 未发布

- 新增 `wechattweak --version` 查看工具版本。
- `versions` 新增 `--details`、`--build`、`--arch` 和 `--json`，使用任一选项即可独立查询配置库，无需读取微信安装包。默认输出保持不变。

## 2.5.0 — 2026-11-27

### 新增

- 新增 M2 / M2 Pro / M2 Max / M2 Ultra 主机识别，`doctor` 与 `doctor --json` 会报告 `chip`、`model`、`is_m2` 和 `host_arch`。
- 新增 `make build-m2`，生成 Apple Silicon 专用的 arm64 二进制；通用构建仍由 `make build` 生成。
- 新增微信 **4.2.1.12（build 270604）** arm64 静默防撤回、留提示防撤回和 8 个自动更新拦截点。
- `signatures.json` 支持按签名代覆盖 `off_cbz`，Swift 签名表与 Python 定位器保持同步。

### 修复与改进

- 修正 `hw.optional.arm64` 的读取方式，按整数 sysctl 处理，避免 Apple Silicon 架构误判。
- 默认远程补丁库切换为本仓库 `main` 分支的 `config.json`。
- README 更新最新支持构建、M2 构建方式和 270604 验证范围。

### 验证

- `swift test`：75 项通过，1 项按设计跳过，0 失败。
- `python3 tools/gen_signatures.py --check`：生成表与 JSON 一致。
- 官网 DMG 仅在临时副本验证：静默与留提示补丁、重复执行、恢复、entitlements 保留及 `codesign --verify --deep --strict`。

### 已知限制

- 270604 仅适配 arm64，尚未提供或验证 x86_64 补丁点。
- 尚未使用真实账号进行聊天撤回端到端测试；实际防撤回行为需在目标账号上确认。
