// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "EthanDock",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "EthanDock", targets: ["EthanDock"])
    ],
    targets: [
        .executableTarget(
            name: "EthanDock",
            path: "Sources/EthanDock"
        )
    ],
    swiftLanguageVersions: [.v5]
)
