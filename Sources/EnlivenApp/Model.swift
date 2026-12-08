// One dropped video and what becomes of it, and the list of them.
import AVFoundation
import AppKit
import EnlivenKit

@MainActor
final class Item: ObservableObject, Identifiable {
    enum State: Equatable {
        case pending
        case working(String)
        case done
        case failed(String)
    }

    let id = UUID()
    let video: URL
    let player: AVPlayer
    @Published var still: URL? { didSet { stale() } }
    /// The whole video's length; 0 until it is read
    @Published private(set) var videoSeconds = 0.0
    /// Where the clip starts in the video
    @Published var start = 0.0 { didSet { clampKey(); stale(); preview() } }
    /// Seconds into the clip; nil means the last frame
    @Published var key: Double? { didSet { stale(); preview() } }
    @Published private(set) var state = State.pending
    @Published private(set) var report: Inspect.Report?
    @Published private(set) var warnings: [String] = []
    @Published private(set) var made: LivePhoto?
    @Published private(set) var added = false

    init(video: URL, still: URL?) {
        self.video = video
        self.still = still
        player = AVPlayer(url: video)
        player.isMuted = true
        Task { await load() }
    }

    var name: String { video.lastPathComponent }
    var isWorking: Bool { if case .working = state { return true } else { return false } }
    var canStart: Bool { videoSeconds > Clip.maxSeconds }
    var maxStart: Double { max(0, videoSeconds - 0.6) }
    /// The clip: from `start`, the rest of the video up to 5 s
    var length: Double { min(Clip.maxSeconds, max(0, videoSeconds - start)) }
    var frames: Int { Int((length * Double(Clip.fps)).rounded(.down)) }
    var lastFrameSeconds: Double { Double(max(0, frames - 1)) / Double(Clip.fps) }
    /// The Lock Screen refuses a key photo in about the first third of a second.
    var minKey: Double { min(0.5, lastFrameSeconds) }
    var keySeconds: Double {
        get { min(max(key ?? lastFrameSeconds, minKey), lastFrameSeconds) }
        set { key = abs(newValue - lastFrameSeconds) < 0.5 / Double(Clip.fps) ? nil : newValue }
    }

    private func load() async {
        do {
            videoSeconds = try await AVURLAsset(url: video).load(.duration).seconds
            preview()
        } catch {
            state = .failed("couldn't read \(name): \(error.localizedDescription)")
        }
    }

    /// Shows the key photo's frame, and plays only the clip.
    func preview() {
        player.pause()
        player.currentItem?.forwardPlaybackEndTime = CMTime(seconds: start + length, preferredTimescale: 600)
        player.seek(to: CMTime(seconds: start + keySeconds, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
    }

    func playClip() {
        player.seek(to: CMTime(seconds: start, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero) { [player] _ in
            player.play()
        }
    }

    private func clampKey() { if let key, key > lastFrameSeconds { self.key = nil } }

    /// Settings changed after it was made: the files no longer match.
    private func stale() {
        guard !isWorking, state != .pending || made != nil else { return }
        state = .pending
        report = nil
        made = nil
        warnings = []
        added = false
    }

    /// Makes the Live Photo, checks it as `enliven --inspect` does, and adds it to Photos if every check passes.
    func convert(into folder: URL, addToPhotos: Bool = true) async {
        guard !isWorking, videoSeconds > 0 else { return }
        state = .working("Making the Live Photo…")
        report = nil
        made = nil
        warnings = []
        added = false
        let (video, still, key, start, length) = (self.video, self.still, keySeconds, start, length)
        do {
            let (photo, warned) = try await Task.detached(priority: .userInitiated) {
                var warned: [String] = []
                let photo = try await LivePhoto.make(video: video, still: still, key: key, from: start, length: length,
                                                     folder: folder, warn: { warned.append($0) })
                return (photo, warned)
            }.value
            made = photo
            warnings = warned
            state = .working("Checking it…")
            let report = await Inspect.report(movie: photo.movie, photo: photo.photo)
            self.report = report
            guard report.ok else { state = .failed("It is missing something the Lock Screen needs; see the checks."); return }
            if addToPhotos {
                state = .working("Adding to Photos…")
                try await Library.add(photo: photo.photo, movie: photo.movie, denied: """
                    Enliven may not add to Photos. Allow it in System Settings → Privacy & Security → Photos.
                    """)
                added = true
            }
            state = .done
        } catch {
            state = .failed("\(error)")
        }
    }

    func revealFiles() {
        guard let made else { return }
        NSWorkspace.shared.activateFileViewerSelecting([made.movie, made.photo])
    }
}

@MainActor
final class Batch: ObservableObject {
    @Published var items: [Item] = []
    @Published var selection: Item.ID?
    @Published private(set) var running = false

    /// Where the Live Photos' files go before Photos copies them in.
    let folder: URL = {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appendingPathComponent("Enliven", isDirectory: true)
    }()

    var selected: Item? { items.first { $0.id == selection } }
    var pending: [Item] { items.filter { !$0.added && !$0.isWorking } }

    /// Videos become items; pictures pair with a dropped video, or with an item that has no still yet.
    func add(_ urls: [URL]) {
        let pictures = urls.filter(Pairing.isPicture)
        var unpaired = pictures
        for video in urls.filter(Pairing.isVideo) where !items.contains(where: { $0.video == video }) {
            let still = Pairing.still(for: video, among: pictures)
            unpaired.removeAll { $0 == still }
            items.append(Item(video: video, still: still))
        }
        for item in items where item.still == nil {
            if let still = Pairing.still(for: item.video, among: unpaired) { item.still = still }
        }
        if selection == nil || selected == nil { selection = items.first?.id }
    }

    func remove(_ item: Item) {
        items.removeAll { $0.id == item.id }
        if selection == item.id { selection = items.first?.id }
    }

    /// One after another, so Photos asks once and the Mac isn't encoding several at a time.
    func addAll() async {
        guard !running else { return }
        running = true
        defer { running = false }
        for item in pending {
            selection = item.id
            await item.convert(into: folder)
        }
    }
}
