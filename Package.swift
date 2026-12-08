// swift-tools-version:5.9
// livewall: turns a short video into a Live Photo the iPhone Lock Screen will play as a moving
// wallpaper. LivewallKit does the work; `livewall` is the command-line tool.
import PackageDescription

let package = Package(
    name: "livewall",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "livewall", targets: ["livewall"]),
        .library(name: "LivewallKit", targets: ["LivewallKit"]),
    ],
    targets: [
        .target(name: "LivewallKit", path: "Sources/LivewallKit"),
        .executableTarget(
            name: "livewall",
            dependencies: ["LivewallKit"],
            path: "Sources/livewall",
            linkerSettings: [
                // An Info.plist inside the binary, so macOS can ask for Photos access on its behalf.
                .unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist", "-Xlinker", "Support/Info.plist"]),
            ]
        ),
    ]
)
