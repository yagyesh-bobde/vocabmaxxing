// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DevWords",
    platforms: [.macOS(.v13)],
    targets: [
        // Words, CSV files and shuffling. No UI, so it is easy to test.
        .target(name: "DevWordsCore"),
        .executableTarget(name: "DevWords", dependencies: ["DevWordsCore"]),
        .testTarget(name: "DevWordsCoreTests", dependencies: ["DevWordsCore"]),
    ]
)
