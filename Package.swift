// swift-tools-version: 5.10
import PackageDescription

let package = Package(name: "FidgetEngine", targets: [
    .target(name: "FidgetEngine", path: "Engine"),
    .testTarget(name: "EngineTests", dependencies: ["FidgetEngine"], path: "Tests")
])
