// AVKit's player view, made here and handed to SwiftUI as a plain NSView (see PlayerView).
import AVKit

func makePlayerView(_ player: AVPlayer) -> NSView {
    let view = AVPlayerView()
    view.controlsStyle = .floating
    view.player = player
    return view
}
