// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Vocabmaxxing",
    platforms: [.macOS(.v13)],
    targets: [
        // Words, CSV files and shuffling. No UI, so it is easy to test.
        .target(name: "VocabmaxxingCore"),
        .executableTarget(name: "Vocabmaxxing", dependencies: ["VocabmaxxingCore"]),
        .testTarget(name: "VocabmaxxingCoreTests", dependencies: ["VocabmaxxingCore"], exclude: ["Questions"]),
    ]
)
