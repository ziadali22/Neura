import SwiftUI
import AVFoundation
import UIKit

/// A simple video player view with no controls and a transparent background.
struct VideoPlayerView: UIViewRepresentable {
    let player: AVPlayer
    var videoGravity: AVLayerVideoGravity = .resizeAspect

    func makeUIView(context: Context) -> _PlayerLayerView {
        let view = _PlayerLayerView()
        view.setPlayer(player, videoGravity: videoGravity)
        return view
    }

    func updateUIView(_ uiView: _PlayerLayerView, context: Context) {
        uiView.setVideoGravity(videoGravity)
    }
}

// MARK: - Internal UIView

final class _PlayerLayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) { fatalError() }

    func setPlayer(_ player: AVPlayer, videoGravity: AVLayerVideoGravity = .resizeAspect) {
        playerLayer.player = player
        playerLayer.videoGravity = videoGravity
        playerLayer.backgroundColor = UIColor.clear.cgColor
    }

    func setVideoGravity(_ videoGravity: AVLayerVideoGravity) {
        playerLayer.videoGravity = videoGravity
    }
}
