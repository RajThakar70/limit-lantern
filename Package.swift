// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LimitLantern",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0"),
    ],
    targets: [
        .executableTarget(name: "LimitLantern", dependencies: [.product(name: "Sparkle", package: "Sparkle")]),
        .testTarget(name: "LimitLanternTests", dependencies: ["LimitLantern"]),
    ]
)
