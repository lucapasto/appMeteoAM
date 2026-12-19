// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MeteoAMWidget",
    defaultLocalization: "it",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "MeteoAMWidget", targets: ["MeteoAMWidget"])
    ],
    targets: [
        .executableTarget(
            name: "MeteoAMWidget",
            path: "Sources/MeteoAMWidget"
        ),
        .testTarget(
            name: "MeteoAMWidgetTests",
            dependencies: ["MeteoAMWidget"],
            path: "Tests/MeteoAMWidgetTests"
        )
    ]
)
