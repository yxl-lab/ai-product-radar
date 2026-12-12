// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Relaywatch",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Relaywatch", targets: ["Relaywatch"])],
    targets: [
        .target(name: "RelayCore"),
        .executableTarget(name: "Relaywatch", dependencies: ["RelayCore"]),
        .executableTarget(name: "RelayCoreTests", dependencies: ["RelayCore"], path: "Tests/RelayCoreTests")
    ]
)
