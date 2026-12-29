// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "RightWord",
    platforms: [.macOS(.v13)],
    targets: [
        // Words, CSV files and shuffling. No UI, so it is easy to test.
        .target(name: "RightWordCore"),
        .executableTarget(name: "RightWord", dependencies: ["RightWordCore"]),
        .testTarget(name: "RightWordCoreTests", dependencies: ["RightWordCore"]),
    ]
)
