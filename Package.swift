// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "Penfold",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(name: "Penfold", targets: ["Penfold"]),
        .executable(name: "PenfoldTestApp", targets: ["PenfoldTestApp"]),
    ],
    targets: [
        .target(
            name: "Penfold",
            path: "Sources/Penfold"
        ),
        .executableTarget(
            name: "PenfoldTestApp",
            dependencies: ["Penfold"],
            path: "Sources/PenfoldTestApp"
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
