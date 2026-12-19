// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SingKhmer",
    platforms: [.macOS(.v11)],
    targets: [
        .target(name: "SingKhmerCore"),
        .executableTarget(name: "SingKhmerIME", dependencies: ["SingKhmerCore"]),
        .testTarget(name: "SingKhmerCoreTests", dependencies: ["SingKhmerCore"])
    ]
)
