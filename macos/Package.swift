// swift-tools-version:5.9
// Lusoria Server for macOS: a menu-bar app that runs the Lusoria server.
// scripts/build-mac-app.sh builds it into Lusoria Server.app with the server
// and FFmpeg inside; `swift test` runs the tests.
import PackageDescription

let package = Package(
    name: "LusoriaServer",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.6.4"),
    ],
    targets: [
        .executableTarget(
            name: "LusoriaServer",
            dependencies: ["LusoriaServerCore", .product(name: "Sparkle", package: "Sparkle")],
            path: "Sources/LusoriaServer",
            // Sparkle.framework sits in Contents/Frameworks.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .target(name: "LusoriaServerCore", path: "Sources/LusoriaServerCore"),
        .testTarget(name: "LusoriaServerCoreTests", dependencies: ["LusoriaServerCore"], path: "Tests/LusoriaServerCoreTests"),
    ]
)
