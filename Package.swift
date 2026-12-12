// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AIProductRadar",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "AIProductRadar", targets: ["AIProductRadar"])],
    targets: [
        .target(name: "RadarCore"),
        .executableTarget(name: "AIProductRadar", dependencies: ["RadarCore"]),
        .executableTarget(name: "RadarCoreTests", dependencies: ["RadarCore"], path: "Tests/RadarCoreTests")
    ]
)
