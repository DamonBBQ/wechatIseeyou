# wechatIseeyou

A macOS utility for checking and managing WeChat installations. **2.8.0** adds Apple Silicon support for the **4.2.1.100 website build (270692)**.

**[Download 2.8.0 for Apple Silicon (arm64) · ZIP](https://github.com/DamonBBQ/wechatIseeyou/releases/download/2.8.0/wechatIseeyou-2.8.0-arm64.zip)** · [Release notes and SHA-256](https://github.com/DamonBBQ/wechatIseeyou/releases/tag/2.8.0)

[中文](README.md) · [Changelog](CHANGELOG.md) · [Documentation archive](docs/archive/) · [AGPL-3.0](LICENSE)

## Installation

**Install the ZIP** (Apple Silicon, macOS 12 or later)

Unzip the download and drag `wechatIseeyou.app` into Applications. The app is ad-hoc signed and has not been notarized by Apple.

**Build from source** (requires Git and a Swift 6 toolchain)

```sh
git clone https://github.com/DamonBBQ/wechatIseeyou.git
cd wechatIseeyou
make monitor
open .build/wechatIseeyou.app
```

The bundle includes the command-line tool and an offline catalog.

## Features

| Interface | Capabilities |
| --- | --- |
| Overview | Check the installed version, build, architecture and running status. Press ⌘R to refresh. |
| Compatibility | Search offline by release, build or architecture, even without WeChat installed. |
| Diagnostics | Check signing, entitlements, SIP and write access. Copy or export JSON. |
| Command line | On supported builds, manage silent or keep-notice anti-recall, update blocking, additional instances and restoration. |

The Chinese-language GUI runs read-only checks locally. After building, use these commands to query the catalog and inspect the installed app.

```sh
.build/release/wechattweak versions --release 4.2.1 --arch arm64
.build/release/wechattweak doctor
```

## WeChat build history

| Website release | Build | Supported architectures |
| --- | --- | --- |
| 4.2.1.100 | 270692 | arm64 |
| 4.2.1.12 | 270604 | arm64 |
| 4.2.0.54 | 270390 | arm64, x86_64 |

Check the **build and architecture** together. The 4.2.1 entries cover Apple Silicon only. Recall behavior in live chats remains unverified. [Full build history](docs/archive/README.en.md#supported-versions)

## Tool version history

| Version | Highlights |
| --- | --- |
| 2.8.0 | Added build 270692, release search and separate handling of read-only disk images |
| 2.7.0 | Introduced the native SwiftUI app and diagnostic exports |
| 2.6.0 | Added offline lookup, architecture filters and JSON output |
| 2.5.0 | Added build 270604, M2 detection and an arm64 build option |
