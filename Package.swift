// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MacGMR5X",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "GMR5XCore", targets: ["GMR5XCore"]),
        .executable(name: "gmr5xprobe", targets: ["GMR5XProbeCLI"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0"),
    ],
    targets: [
        .target(
            name: "GMR5XCore",
            linkerSettings: [
                .linkedFramework("IOKit"),
            ]
        ),
        .executableTarget(
            name: "GMR5XProbeCLI",
            dependencies: [
                "GMR5XCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .testTarget(
            name: "GMR5XCoreTests",
            dependencies: ["GMR5XCore"]
        ),
    ]
)
