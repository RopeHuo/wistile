// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Wistile",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "Wistile", targets: ["Wistile"])
    ],
    targets: [
        .target(
            name: "Wistile",
            path: "ios/Sources/Wistile"
        ),
        .testTarget(
            name: "WistileTests",
            dependencies: ["Wistile"],
            path: "ios/Tests/WistileTests"
        )
    ]
)
