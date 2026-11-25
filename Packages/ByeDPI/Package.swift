// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ByeDPI",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "ByeDPIKit", targets: ["ByeDPIKit"]),
    ],
    targets: [
        .target(
            name: "ByeDPIC",
            exclude: [
                "commit-id",
                "byedpi/.gitignore",
            ],
            resources: [
                .copy("PrivacyInfo.xcprivacy"),
                .copy("byedpi/LICENSE"),
            ],
            publicHeadersPath: "include",
            cSettings: [
                .headerSearchPath("byedpi"),
                .define("main", to: "ciadpi_main"),
                // Vendored byedpi is 32-bit-oriented; silence Darwin 64-bit noise without patching C.
                .unsafeFlags(["-Wno-shorten-64-to-32"]),
            ]
        ),
        .target(
            name: "ByeDPIKit",
            dependencies: ["ByeDPIC"],
            resources: [.copy("PrivacyInfo.xcprivacy")]
        ),
    ],
    cLanguageStandard: .c17
)
