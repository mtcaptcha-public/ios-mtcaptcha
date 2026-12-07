// swift-tools-version:5.9

import PackageDescription

let package = Package(
    name: "MTCaptcha",
    platforms: [
        .iOS(.v13)
    ],
    products: [
        .library(
            name: "MTCaptcha",
            targets: ["MTCaptcha"]
        )
    ],
    targets: [
        .target(
            name: "MTCaptcha",
            path: "Sources/MTCaptcha"
        ),
        .testTarget(
            name: "MTCaptchaTests",
            dependencies: ["MTCaptcha"],
            path: "Tests/MTCaptchaTests"
        )
    ]
)
