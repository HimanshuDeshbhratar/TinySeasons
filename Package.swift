// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TinySeasons",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "TinySeasons", targets: ["TinySeasons"])],
    targets: [
        .target(name: "TinySeasonsCore"),
        .executableTarget(name: "TinySeasons", dependencies: ["TinySeasonsCore"], resources: [.copy("ChristmasArt"), .copy("Branding")]),
        .testTarget(name: "TinySeasonsCoreTests", dependencies: ["TinySeasonsCore"])
    ]
)
