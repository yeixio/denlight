// swift-tools-version:5.9
// Denlight Server for macOS: a menu-bar app that runs the Denlight server.
// scripts/build-mac-app.sh builds it into Denlight Server.app with the server
// and FFmpeg inside; `swift test` runs the tests.
import PackageDescription

let package = Package(
    name: "DenlightServer",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.6.4"),
    ],
    targets: [
        .executableTarget(
            name: "DenlightServer",
            dependencies: ["DenlightServerCore", .product(name: "Sparkle", package: "Sparkle")],
            path: "Sources/DenlightServer",
            // Sparkle.framework sits in Contents/Frameworks.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .target(name: "DenlightServerCore", path: "Sources/DenlightServerCore"),
        .testTarget(name: "DenlightServerCoreTests", dependencies: ["DenlightServerCore"], path: "Tests/DenlightServerCoreTests"),
    ]
)
