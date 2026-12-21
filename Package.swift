// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ProfileSwitch",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "ProfileSwitchCore", targets: ["ProfileSwitchCore"]),
        .executable(name: "ProfileSwitch", targets: ["ProfileSwitch"]),
    ],
    targets: [
        .target(
            name: "ProfileSwitchCore",
            path: "Sources/ProfileSwitchCore"
        ),
        .executableTarget(
            name: "ProfileSwitch",
            dependencies: ["ProfileSwitchCore"],
            path: "Sources/ProfileSwitch"
        ),
        .testTarget(
            name: "ProfileSwitchTests",
            dependencies: ["ProfileSwitchCore"],
            path: "Tests/ProfileSwitchTests"
        ),
    ]
)
