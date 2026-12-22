// swift-tools-version:6.0

import PackageDescription

let package = Package(
    name: "wechatIseeyou",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(name: "wechatIseeyou", targets: ["WeChatMonitor"]),
        .executable(
            name: "wechattweak",
            targets: [
                "WeChatTweak"
            ]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.6.0")
    ],
    targets: [
        .executableTarget(name: "WeChatMonitor"),
        .testTarget(name: "WeChatMonitorTests", dependencies: ["WeChatMonitor"]),
        .executableTarget(
            name: "WeChatTweak",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ]
        ),
        .testTarget(
            name: "WeChatTweakTests",
            dependencies: ["WeChatTweak"]
        )
    ]
)
