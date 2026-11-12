// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BiblatexAPA",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "BiblatexAPA", targets: ["BiblatexAPA"])
    ],
    dependencies: [
        // SQLite for Linux. macOS imports the SDK's `SQLite3` module; Linux has no such module and the official
        // Swift images ship no `sqlite3.h`, so the Linux build uses swiftlang's packaged SQLite. The package is
        // declared for every platform and its product is attached only on Linux, so one Package.resolved serves
        // both platforms and macOS does not compile it.
        .package(url: "https://github.com/swiftlang/swift-toolchain-sqlite.git", .upToNextMinor(from: "1.0.9")),
    ],
    targets: [
        .target(
            name: "BiblatexAPA",
            dependencies: [
                .product(name: "SwiftToolchainCSQLite", package: "swift-toolchain-sqlite",
                         condition: .when(platforms: [.linux])),
            ],
            path: "Sources/BiblatexAPA"
        ),
        .testTarget(
            name: "BiblatexAPATests",
            dependencies: ["BiblatexAPA"],
            path: "Tests/BiblatexAPATests"
        )
    ]
)
