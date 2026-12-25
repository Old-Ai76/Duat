// swift-tools-version:5.9
import PackageDescription

// Used only to run the logic tests quickly. The app itself is built from project.yml.
let package = Package(
    name: "DuatCore",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(name: "DuatCore", path: "Core"),
        .testTarget(name: "DuatCoreTests", dependencies: ["DuatCore"], path: "Tests"),
    ]
)
