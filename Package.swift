// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FocusTasks",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "FocusTasks", targets: ["FocusTasks"])
    ],
    targets: [
        .executableTarget(name: "FocusTasks"),
        .testTarget(name: "FocusTasksTests", dependencies: ["FocusTasks"])
    ]
)
