// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Downstream",
    platforms: [.macOS("27.0")],
    products: [.executable(name: "Downstream", targets: ["Downstream"])],
    targets: [
        .executableTarget(name: "Downstream", path: "Sources")
    ],
    swiftLanguageModes: [.v6]
)
