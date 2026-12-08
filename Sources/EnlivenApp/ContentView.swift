// The window: the list of videos on the left, the selected one on the right.
import AVFoundation
import EnlivenKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var batch: Batch
    @State private var dropping = false

    var body: some View {
        NavigationSplitView {
            List(selection: $batch.selection) {
                ForEach(batch.items) { item in
                    Row(item: item)
                        .tag(item.id)
                        .contextMenu { Button("Remove") { batch.remove(item) }.disabled(item.isWorking) }
                }
            }
            .navigationSplitViewColumnWidth(min: 220, ideal: 280)
            .overlay {
                if batch.items.isEmpty {
                    Text("Drop videos here").foregroundStyle(.secondary)
                }
            }
        } detail: {
            if let item = batch.selected {
                Detail(item: item).id(item.id)
            } else {
                DropHint()
            }
        }
        .toolbar {
            ToolbarItemGroup {
                Button { batch.add(openPanel()) } label: { Label("Add Videos", systemImage: "plus") }
                    .help("Add videos, and optionally a key photo picture for each")
                Button {
                    Task { await batch.addAll() }
                } label: {
                    Label("Add All to Photos", systemImage: "square.and.arrow.down.on.square")
                }
                .help("Make each Live Photo in turn and add it to Photos")
                .disabled(batch.running || batch.pending.isEmpty)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $dropping) { providers in
            Task { batch.add(await fileURLs(providers)) }
            return true
        }
        .overlay {
            if dropping {
                RoundedRectangle(cornerRadius: 12).stroke(Color.accentColor, lineWidth: 4).padding(4).allowsHitTesting(false)
            }
        }
    }
}

private struct DropHint: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(width: 96, height: 96)
            Text("Bring your Lock Screen to life").font(.title2.bold())
            Text("Drop short videos here. Each becomes a Live Photo wallpaper that moves.")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            Text("Add a PNG or JPEG with the same name (or an AfterGlow \"-pair-\" picture) to use it as the key photo.")
                .foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth: 420)
        }
        .padding()
    }
}

private struct Row: View {
    @ObservedObject var item: Item

    var body: some View {
        HStack(spacing: 8) {
            StatusIcon(item: item)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).lineLimit(1).truncationMode(.middle)
                Text(item.still.map { "Key photo: \($0.lastPathComponent)" } ?? "Key photo from the video")
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }
        }
        .padding(.vertical, 2)
    }
}

private struct StatusIcon: View {
    @ObservedObject var item: Item

    var body: some View {
        switch item.state {
        case .pending: Image(systemName: "circle").foregroundStyle(.secondary)
        case .working: ProgressView().controlSize(.small)
        case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        case .failed: Image(systemName: "xmark.octagon.fill").foregroundStyle(.red)
        }
    }
}

private struct Detail: View {
    @ObservedObject var item: Item
    @EnvironmentObject var batch: Batch

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 16) {
                    PlayerView(player: item.player)
                        .frame(minWidth: 240, maxWidth: .infinity, minHeight: 320, maxHeight: 420)
                    if let still = item.still {
                        VStack(spacing: 6) {
                            if let image = NSImage(contentsOf: still) {
                                Image(nsImage: image).resizable().scaledToFit().frame(maxWidth: 200, maxHeight: 380)
                            }
                            Text("Key photo picture").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }

                Text(item.name).font(.title3.bold()).lineLimit(1).truncationMode(.middle)

                Form {
                    if item.canStart {
                        LabeledContent("Clip starts at") {
                            HStack {
                                Slider(value: $item.start, in: 0...item.maxStart)
                                Text("\(fmt(item.start)) s").monospacedDigit().frame(width: 60, alignment: .trailing)
                            }
                        }
                        Text("The Lock Screen plays at most 5 s; the clip is the \(fmt(item.length)) s from here.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    LabeledContent("Key photo at") {
                        HStack {
                            Slider(value: $item.keySeconds, in: item.minKey...max(item.minKey + 0.001, item.lastFrameSeconds))
                            Text("\(fmt(item.keySeconds)) s").monospacedDigit().frame(width: 60, alignment: .trailing)
                        }
                    }
                    Text(item.key == nil ? "The last frame. Never in the first 0.5 s, which the Lock Screen refuses."
                                         : "Never in the first 0.5 s, which the Lock Screen refuses.")
                        .font(.caption).foregroundStyle(.secondary)
                    if item.still != nil {
                        Text("Your picture is the key photo, so it should show the frame at this time.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    LabeledContent("Key photo picture") {
                        HStack {
                            Text(item.still?.lastPathComponent ?? "A frame from the video").lineLimit(1).truncationMode(.middle)
                            Button("Choose…") { chooseStill() }
                            if item.still != nil { Button("Use the Video's Frame") { item.still = nil } }
                        }
                    }
                }
                .disabled(item.isWorking)

                HStack {
                    Button { item.playClip() } label: { Label("Play Clip", systemImage: "play.fill") }
                    Spacer()
                    if item.made != nil {
                        Button("Show Files in Finder") { item.revealFiles() }
                    }
                    Button {
                        Task { await item.convert(into: batch.folder) }
                    } label: {
                        Label(item.added ? "Added to Photos" : "Add to Photos", systemImage: "photo.badge.plus")
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(item.isWorking || item.added || batch.running)
                }

                Status(item: item)
                if let report = item.report { Checks(report: report) }
            }
            .padding(20)
        }
    }

    private func chooseStill() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.directoryURL = item.video.deletingLastPathComponent()
        panel.message = "Choose a picture of the frame at the key photo's time, the same shape as the video."
        if panel.runModal() == .OK, let url = panel.url { item.still = url }
    }
}

private struct Status: View {
    @ObservedObject var item: Item

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch item.state {
            case .pending: EmptyView()
            case .working(let text):
                HStack { ProgressView().controlSize(.small); Text(text) }
            case .done:
                Label(item.added ? "Added to Photos as a Live Photo. On the iPhone: Settings → Wallpaper → Add New Wallpaper → Photos."
                                 : "Made the Live Photo.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            case .failed(let text):
                Label(text, systemImage: "xmark.octagon.fill").foregroundStyle(.red).textSelection(.enabled)
            }
            ForEach(item.warnings, id: \.self) { text in
                Label(text, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
        }
    }
}

/// The `enliven --inspect` checks, green or red.
private struct Checks: View {
    let report: Inspect.Report

    var body: some View {
        GroupBox("Lock Screen checks") {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(report.lines, id: \.self) { line in
                    switch line.kind {
                    case .pass: Label(line.text, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    case .fail: Label(line.text, systemImage: "xmark.circle.fill").foregroundStyle(.red)
                    case .note: Label(line.text, systemImage: "info.circle").foregroundStyle(.secondary)
                    }
                }
                Text(report.summary).bold().padding(.top, 4)
            }
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private func fileURLs(_ providers: [NSItemProvider]) async -> [URL] {
    var urls: [URL] = []
    for provider in providers where provider.canLoadObject(ofClass: URL.self) {
        let url: URL? = await withCheckedContinuation { done in
            _ = provider.loadObject(ofClass: URL.self) { url, _ in done.resume(returning: url) }
        }
        if let url { urls.append(url) }
    }
    return urls
}

/// The movie preview. (AVKit stays out of this file: an app built by SwiftPM without Xcode crashes
/// when SwiftUI and AVKit meet in one file, in their cross-import overlay.)
private struct PlayerView: NSViewRepresentable {
    let player: AVPlayer
    func makeNSView(context: Context) -> NSView { makePlayerView(player) }
    func updateNSView(_ view: NSView, context: Context) {}
}
