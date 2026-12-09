// swift-tools-version: 6.0
import PackageDescription

let grdb: Target.Dependency = .product(name: "GRDB", package: "GRDB.swift")

let package = Package(
    name: "DiffloomCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "DiffloomCore", targets: ["DiffloomCore"]),
    ],
    dependencies: [
        // The only dependency. Ask before adding another.
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.0.0"),
    ],
    targets: [
        .target(name: "DiffloomCore", dependencies: [grdb]),
        .testTarget(name: "DiffloomCoreTests", dependencies: ["DiffloomCore", grdb]),
    ]
)
