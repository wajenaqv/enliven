// `livewall --inspect`: checks a Live Photo's movie (and key photo) for what the Lock Screen needs,
// as far as anyone outside Apple knows: HEVC, at most 1920 px and 5 s, a live-photo-info sample per
// frame, a still-image-time sample after 0 s, and the same content identifier in both files.
import AVFoundation
import ImageIO

enum Inspect {
    static func run(movie: URL, photo: URL?) async -> Bool {
        var ok = true
        func check(_ pass: Bool, _ text: String) {
            print("\(pass ? "ok  " : "FAIL") \(text)")
            if !pass { ok = false }
        }
        do {
            let asset = AVURLAsset(url: movie)
            let duration = try await asset.load(.duration).seconds
            check(duration <= Clip.maxSeconds + 0.01, "length \(fmt(duration)) s (at most 5)")

            let id = try await contentIdentifier(asset)
            check(id != nil, "content identifier \(id ?? "missing")")

            let videos = try await asset.loadTracks(withMediaType: .video)
            if let track = videos.first {
                let (size, formats) = try await track.load(.naturalSize, .formatDescriptions)
                let codec = formats.first.map { fourCC(CMFormatDescriptionGetMediaSubType($0)) } ?? "?"
                check(codec == "hvc1" || codec == "hev1", "video codec \(codec) (HEVC)")
                check(max(size.width, size.height) <= Clip.maxSide, "video \(Int(size.width)) × \(Int(size.height)) (long side at most 1920)")
                let frames = try await countSamples(track, in: asset)
                print("     \(frames) video frames")

                var info = -1, stillTimes: [Double] = []
                for meta in try await asset.loadTracks(withMediaType: .metadata) {
                    let keys = try await meta.load(.formatDescriptions).flatMap { identifiers($0) }
                    if keys.contains(where: { $0.hasSuffix(LiveMetadata.infoKey) }) {
                        info = try await countSamples(meta, in: asset)
                    }
                    if keys.contains(where: { $0.hasSuffix(LiveMetadata.stillTimeKey) }) {
                        // The reader gives the sample's own time; an empty edit at the track's start puts it
                        // later in the movie, so add where the track starts on the movie's timeline.
                        let segments = try await meta.load(.segments)
                        let start = segments.first(where: { !$0.isEmpty })?.timeMapping.target.start.seconds ?? 0
                        stillTimes = try await sampleTimes(meta, in: asset).map { max($0, start) }
                    }
                }
                check(info == frames, "live-photo-info samples: \(info < 0 ? "no track" : String(info)) (one per frame)")
                check(stillTimes.count == 1 && stillTimes[0] > 0, "still-image-time at \(stillTimes.map { fmt($0) }.joined(separator: ", ")) s (one sample, after 0 s)")
                if let t = stillTimes.first { check(t >= 0.4, "key photo \(fmt(t)) s in (0.5 s or later is safe)") }
            } else {
                check(false, "no video track")
            }

            if let photo {
                let photoID = makerNoteID(photo)
                check(photoID != nil && photoID == id, "key photo's identifier \(photoID ?? "missing") (same as the movie's)")
            }
        } catch {
            check(false, "couldn't read \(movie.lastPathComponent): \(error.localizedDescription)")
        }
        print(ok ? "Looks like a Lock Screen Live Photo." : "Something the Lock Screen needs is missing.")
        return ok
    }

    static func contentIdentifier(_ asset: AVAsset) async throws -> String? {
        let items = try await asset.load(.metadata)
        let found = AVMetadataItem.metadataItems(from: items, filteredByIdentifier: .quickTimeMetadataContentIdentifier)
        return try await found.first?.load(.stringValue)
    }

    static func identifiers(_ format: CMFormatDescription) -> [String] {
        (CMMetadataFormatDescriptionGetIdentifiers(format) as? [String]) ?? []
    }

    static func countSamples(_ track: AVAssetTrack, in asset: AVAsset) async throws -> Int {
        try await sampleTimes(track, in: asset).count
    }

    static func sampleTimes(_ track: AVAssetTrack, in asset: AVAsset) async throws -> [Double] {
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
        reader.add(output)
        guard reader.startReading() else { throw reader.error ?? Failure("couldn't read a track") }
        var times: [Double] = []
        while let sample = output.copyNextSampleBuffer() {
            if CMSampleBufferGetNumSamples(sample) > 0 { times.append(CMSampleBufferGetPresentationTimeStamp(sample).seconds) }
        }
        return times
    }

    static func makerNoteID(_ url: URL) -> String? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let apple = props[kCGImagePropertyMakerAppleDictionary] as? [String: Any]
        else { return nil }
        return apple["17"] as? String
    }

    static func fourCC(_ code: FourCharCode) -> String {
        String(bytes: [24, 16, 8, 0].map { UInt8((code >> $0) & 0xFF) }, encoding: .ascii) ?? "?"
    }
}
