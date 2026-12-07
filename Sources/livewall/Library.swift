// Adds a key photo and its movie to Photos as one Live Photo. With iCloud Photos on, it reaches the
// iPhone by itself.
import Foundation
import Photos

enum Library {
    static func add(photo: URL, movie: URL) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw Failure("""
                livewall may not add to Photos. Allow it in System Settings → Privacy & Security → Photos \
                (it may be listed under your terminal app), or run with --no-import and add the two files yourself.
                """)
        }
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, fileURL: photo, options: nil)
                request.addResource(with: .pairedVideo, fileURL: movie, options: nil)
            }, completionHandler: { ok, error in
                if ok { done.resume() } else { done.resume(throwing: error ?? Failure("Photos didn't take the Live Photo")) }
            })
        }
    }
}
