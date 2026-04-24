// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PasteVault",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "PasteVault",
            path: "Sources/PasteVault"
        )
    ]
)
