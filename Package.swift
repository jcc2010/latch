// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Latch",
    platforms: [.macOS("27.0")],
    targets: [
        .target(name: "LatchCore"),
        .executableTarget(name: "Latch", dependencies: ["LatchCore"]),
        .testTarget(name: "LatchCoreTests", dependencies: ["LatchCore"]),
    ]
)
