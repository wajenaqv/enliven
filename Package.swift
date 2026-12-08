// swift-tools-version:5.9
// enliven: turns a short video into a Live Photo the iPhone Lock Screen will play as a moving
// wallpaper. EnlivenKit does the work; `enliven` is the command-line tool and `EnlivenApp` the Mac
// app (bundle it with Scripts/build-app.sh).
import PackageDescription

let package = Package(
    name: "enliven",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "enliven", targets: ["enliven"]),
        .executable(name: "EnlivenApp", targets: ["EnlivenApp"]),
        .library(name: "EnlivenKit", targets: ["EnlivenKit"]),
    ],
    targets: [
        .target(name: "EnlivenKit", path: "Sources/EnlivenKit"),
        .executableTarget(
            name: "enliven",
            dependencies: ["EnlivenKit"],
            path: "Sources/enliven",
            linkerSettings: [
                // An Info.plist inside the binary, so macOS can ask for Photos access on its behalf.
                .unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist", "-Xlinker", "Support/Info.plist"]),
            ]
        ),
        .executableTarget(name: "EnlivenApp", dependencies: ["EnlivenKit"], path: "Sources/EnlivenApp"),
    ]
)
