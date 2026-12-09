// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "HWAEK",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "HWAEK", targets: ["HWAEK"])
    ],
    targets: [
        .executableTarget(
            name: "HWAEK",
            path: "Sources/HWAEK",
            resources: [
                .process("Resources")
            ],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("QuickLookThumbnailing"),
                .linkedFramework("UserNotifications"),
                .linkedFramework("CoreServices"),
                .linkedFramework("IOKit")
            ]
        )
    ]
)
