// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LimitLantern",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "LimitLantern"),
        .testTarget(name: "LimitLanternTests", dependencies: ["LimitLantern"]),
    ]
)
