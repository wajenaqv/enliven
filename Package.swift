// swift-tools-version:5.9
// livewall: a command-line tool for macOS that turns a short video into a Live Photo
// the iPhone Lock Screen will play as a moving wallpaper.
import PackageDescription

let package = Package(
    name: "livewall",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "livewall",
            path: "Sources/livewall",
            linkerSettings: [
                // An Info.plist inside the binary, so macOS can ask for Photos access on its behalf.
                .unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist", "-Xlinker", "Support/Info.plist"]),
            ]
        ),
    ]
)
