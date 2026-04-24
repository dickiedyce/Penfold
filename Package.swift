// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "Penfold",
    platforms: [
        .macOS(.v13),
        .iOS(.v16)
    ],
    products: [
        .library(name: "Penfold", targets: ["Penfold"]),
    ],
    targets: [
        .target(
            name: "Penfold",
            path: "Sources/Penfold"
        ),
        .testTarget(
            name: "PenfoldTests",
            dependencies: ["Penfold"],
            path: "Tests/PenfoldTests",
            resources: [
                .copy("Fixtures")
            ]
        ),
    ]
)
