// swift-tools-version: 6.0
// Game model and scoring, kept out of the app so `swift test` runs in a second on the Mac:
//   cd Core && swift test
import PackageDescription

let package = Package(
    name: "SkullTallyCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "SkullTallyCore", targets: ["SkullTallyCore"]),
    ],
    targets: [
        .target(name: "SkullTallyCore"),
        .testTarget(name: "SkullTallyCoreTests", dependencies: ["SkullTallyCore"]),
    ]
)
