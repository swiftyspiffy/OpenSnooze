// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "OpenSnooze",
    platforms: [.iOS(.v18), .macOS(.v14)],
    dependencies: [.package(url: "https://github.com/attaswift/BigInt.git", exact: "6.0.1")],
    targets: [
        .target(name: "TherapyCore", dependencies: ["BigInt"], path: "Core"),
        .testTarget(name: "TherapyCoreTests", dependencies: ["TherapyCore"], path: "Tests")
    ]
)
