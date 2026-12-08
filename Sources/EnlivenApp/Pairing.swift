// Which dropped picture is which video's key photo. A picture pairs with a video when its name
// (without extension, ignoring case) is the video's, or, for AfterGlow downloads, when
// `afterglow-<name>-duo-live-<screen>.mp4` meets `afterglow-<name>-duo-pair-<screen>.png`
// or `<name>-duo-pair-<screen>.png`.
import Foundation
import UniformTypeIdentifiers

enum Pairing {
    static func isVideo(_ url: URL) -> Bool { conforms(url, to: .movie) }
    static func isPicture(_ url: URL) -> Bool { conforms(url, to: .image) }

    /// The picture names that would pair with this video, lowercased and without extension.
    static func stillNames(for video: URL) -> Set<String> {
        let stem = video.deletingPathExtension().lastPathComponent.lowercased()
        var names: Set<String> = [stem]
        if stem.contains("-live-") { names.insert(stem.replacingOccurrences(of: "-live-", with: "-pair-")) }
        for name in names where name.hasPrefix("afterglow-") { names.insert(String(name.dropFirst("afterglow-".count))) }
        return names
    }

    static func still(for video: URL, among pictures: [URL]) -> URL? {
        let names = stillNames(for: video)
        return pictures.first { names.contains($0.deletingPathExtension().lastPathComponent.lowercased()) }
    }

    private static func conforms(_ url: URL, to type: UTType) -> Bool {
        UTType(filenameExtension: url.pathExtension)?.conforms(to: type) ?? false
    }
}
