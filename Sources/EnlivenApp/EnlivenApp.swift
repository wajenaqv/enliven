// Enliven: drop short videos on the window, pick each one's key photo, and add them to Photos as
// Live Photos the iPhone Lock Screen plays. Being its own app, it asks for Photos access in its own name.
import AppKit
import SwiftUI

@main
struct EnlivenApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @StateObject private var batch = Batch()

    var body: some Scene {
        WindowGroup("Enliven") {
            ContentView()
                .environmentObject(batch)
                .onAppear { delegate.batch = batch }
        }
        .defaultSize(width: 980, height: 680)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Add Videos…") { batch.add(openPanel()) }.keyboardShortcut("o")
            }
        }
    }
}

/// Files dropped on the Dock icon or opened with "Open With".
final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Files can arrive before the window exists; they wait here until it does.
    private var waiting: [URL] = []
    @MainActor weak var batch: Batch? {
        didSet { if let batch, !waiting.isEmpty { batch.add(waiting); waiting = [] } }
    }
    @MainActor func application(_ application: NSApplication, open urls: [URL]) {
        if let batch { batch.add(urls) } else { waiting += urls }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@MainActor
func openPanel() -> [URL] {
    let panel = NSOpenPanel()
    panel.allowsMultipleSelection = true
    panel.canChooseDirectories = false
    panel.allowedContentTypes = [.movie, .image]
    panel.message = "Choose videos, and optionally a key photo picture for each."
    return panel.runModal() == .OK ? panel.urls : []
}
