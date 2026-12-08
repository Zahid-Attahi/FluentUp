// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LearningCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "LearningCore", targets: ["LearningCore"])],
    targets: [
        // Discover sources in Sources/LearningCore so new files join the package target automatically.
        .target(name: "LearningCore"),
        .testTarget(name: "LearningCoreTests", dependencies: ["LearningCore"])
    ]
)
