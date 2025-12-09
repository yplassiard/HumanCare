// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HumanCare",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "HumanCare", targets: ["HumanCare"])
    ],
    dependencies: [
        // SQLite wrapper (optional - can use raw SQLite3)
        // .package(url: "https://github.com/groue/GRDB.swift.git", from: "6.0.0"),
    ],
    targets: [
        .executableTarget(
            name: "HumanCare",
            dependencies: [],
            path: "HumanCare",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "HumanCareTests",
            dependencies: ["HumanCare"],
            path: "HumanCareTests"
        )
    ]
)
