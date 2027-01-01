// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "pliw-mix",
    platforms: [
        .macOS("14.2")
    ],
    products: [
        .executable(
            name: "pliw-mix",
            targets: ["PliwMixApp"]
        ),
        .library(
            name: "PliwMix",
            targets: ["PliwMix"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "CAtomicBridge",
            path: "Sources/CAtomicBridge",
            publicHeadersPath: "include"
        ),
        .target(
            name: "PliwMix",
            dependencies: ["CAtomicBridge"],
            path: "Sources/PliwMix"
        ),
        .executableTarget(
            name: "PliwMixApp",
            dependencies: ["PliwMix"],
            path: "Sources/PliwMixApp"
        ),
        .testTarget(
            name: "PliwMixTests",
            dependencies: ["PliwMix"],
            path: "Tests/PliwMixTests"
        )
    ]
)
