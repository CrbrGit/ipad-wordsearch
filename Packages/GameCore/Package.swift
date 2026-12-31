// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GameCore",
    platforms: [.iOS("26.0"), .macOS("14.0")],
    products: [.library(name: "GameCore", targets: ["GameCore"])],
    targets: [
        // Always optimised: the rules are played again from the start when a game is opened.
        .target(name: "GameCore", swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]),
        .testTarget(name: "GameCoreTests", dependencies: ["GameCore"], resources: [.copy("Resources")]),
    ]
)
