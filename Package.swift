// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Puboost",
    platforms: [.iOS("13.0"), .macOS("10.15")],
    products: [.library(name: "Puboost", targets: ["Puboost"])],
    dependencies: [.package(url: "https://github.com/segmentio/analytics-swift.git", from: "1.10.4")],
    targets: [
        .target(
            name: "Puboost",
            dependencies: [.product(name: "Segment", package: "analytics-swift")],
            resources: [.process("PrivacyInfo.xcprivacy")]
        ),
        .testTarget(name: "PuboostTests", dependencies: ["Puboost"]),
    ]
)
