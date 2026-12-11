// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "KevinsBackyard",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "KevinsBackyard",
            path: "Sources"
        )
    ]
)
