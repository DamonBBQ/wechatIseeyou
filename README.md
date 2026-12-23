# wechatIseeyou

macOS 微信兼容性检查与管理工具。源码版 **2.9.0** 增加安装来源与版本核对。下方公开安装包为 2.8.0。

**[直接下载 2.8.0 · Apple Silicon（arm64）ZIP](https://github.com/DamonBBQ/wechatIseeyou/releases/download/2.8.0/wechatIseeyou-2.8.0-arm64.zip)** · [发布说明与 SHA-256](https://github.com/DamonBBQ/wechatIseeyou/releases/tag/2.8.0)

[English](README_EN.md) · [更新记录](CHANGELOG.md) · [文档归档](docs/archive/) · [AGPL-3.0](LICENSE)

## 安装

**下载安装**（Apple Silicon，macOS 12 及以上）

解压 ZIP，将 `wechatIseeyou.app` 拖入「应用程序」。安装包采用本地临时签名，未经 Apple 公证。

**从源码构建**（需要 Git 和 Swift 6 工具链）

```sh
git clone https://github.com/DamonBBQ/wechatIseeyou.git
cd wechatIseeyou
make monitor
open .build/wechatIseeyou.app
```

应用内置命令行工具和离线配置库。

## 功能

| 入口 | 功能 |
| --- | --- |
| 状态概览 | 查看微信版本、构建号、架构和运行状态，按 ⌘R 重新检查 |
| 版本兼容性 | 按微信版本、构建号或架构离线查询，未安装微信也可使用 |
| 诊断报告 | 检查签名、授权、系统完整性保护和写入权限，复制或导出 JSON |
| 命令行 | 在适配的构建上提供静默或留提示防撤回、自动更新拦截、多开和还原 |

图形界面只做本地检查，不会自动开启防撤回。**App Store 版 4.2.1.35（270627）未收录**，不能沿用官网版配置。

2.9.0 在窗口回到前台时和前台每 30 秒检查安装文件是否变化，发现变化后重新诊断。反馈问题时可在「诊断报告」选择「复制诊断摘要」，省略本机路径、设备型号和签名信息。以下命令可在构建后使用。

```sh
.build/release/wechattweak versions --release 4.2.1 --arch arm64
.build/release/wechattweak doctor
```

## 微信构建记录

| 微信官网版 | 构建号 | 已适配架构 |
| --- | --- | --- |
| 4.2.1.100 | 270692 | arm64 |
| 4.2.1.12 | 270604 | arm64 |
| 4.2.0.54 | 270390 | arm64、x86_64 |

请按**构建号和架构**确认兼容性。4.2.1 暂未适配 Intel，真实账号的聊天撤回效果尚未验证。[查看完整构建记录](docs/archive/README.zh-CN.md#支持的版本)

## 工具版本历史

| 版本 | 主要变化 |
| --- | --- |
| 2.9.0（源码版） | 区分安装来源与匹配状态，自动复查微信更新，支持复制诊断摘要 |
| 2.8.0 | 适配 270692，支持按微信版本搜索，区分只读镜像与本机安装 |
| 2.7.0 | 新增原生 SwiftUI 应用和诊断报告导出 |
| 2.6.0 | 支持离线查询、架构筛选和 JSON 输出 |
| 2.5.0 | 适配 270604，新增 M2 系列识别和 arm64 构建 |
