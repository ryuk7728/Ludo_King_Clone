// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LudoCore",
    platforms: [.iOS("26.0"), .macOS(.v15)],
    products: [.library(name: "LudoCore", targets: ["LudoCore"])],
    targets: [
        .target(name: "LudoCore"),
        .testTarget(name: "LudoCoreTests", dependencies: ["LudoCore"])
    ]
)
