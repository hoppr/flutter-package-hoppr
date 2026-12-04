// swift-tools-version: 5.9
// Swift Package Manager integration of the Hoppr Flutter plugin (Flutter SPM mode,
// `flutter config --enable-swift-package-manager`). CocoaPods uses ../hoppr_sdk.podspec.

import PackageDescription

let package = Package(
    name: "hoppr_sdk",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "hoppr-sdk", targets: ["hoppr_sdk"])
    ],
    dependencies: [
        // Version set by the publish pipeline, same as the Flutter SDK version
        .package(url: "https://github.com/hoppr/swift-package-manager-ios-hoppr.git", exact: "2.0.10-dev")
    ],
    targets: [
        .target(
            name: "hoppr_sdk",
            dependencies: [
                .product(name: "HopprSDK", package: "swift-package-manager-ios-hoppr")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
