import SwiftUI
import AVFoundation

struct OnboardingStopSearchingStep: View {
    @ObservedObject var viewModel: OnboardingViewModel
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var player = AVQueuePlayer()
    @State private var looper: AVPlayerLooper?
    @State private var showHero = false
    @State private var showText = false
    @State private var showButton = false

    /// Figma `2864:9919` on a 430×932 frame.
    private enum Layout {
        static let frameHeight: CGFloat = 932
        static let heroHeight: CGFloat = 608
        static let heroToText: CGFloat = 50
        static let textInset: CGFloat = 22
        static let titleSubtitleSpacing: CGFloat = 12
        /// Figma chrome y=70 minus 44pt status bar.
        static let chromeBelowStatusBar: CGFloat = 26
    }

    var body: some View {
        GeometryReader { geo in
            let topInset = geo.safeAreaInsets.top
            let fullHeight = geo.size.height + topInset + geo.safeAreaInsets.bottom
            let heroHeight = fullHeight * (Layout.heroHeight / Layout.frameHeight)
            let layoutHeroHeight = max(heroHeight - topInset, 0)

            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    loopingHero
                        .frame(width: geo.size.width, height: heroHeight)
                        .offset(y: -topInset)

                    topChrome
                        .padding(.top, Layout.chromeBelowStatusBar)
                }
                .frame(height: layoutHeroHeight, alignment: .top)

                textSection

                Spacer(minLength: 8)

                OnboardingContinueButton(action: viewModel.advance)
                    .opacity(showButton ? 1 : 0)
                    .offset(y: showButton ? 0 : 24)
                    .animation(
                        reduceMotion ? .none : .spring(response: 0.55, dampingFraction: 0.85),
                        value: showButton
                    )
            }
        }
        .task { await runAnimationSequence() }
        .onDisappear { player.pause() }
    }

    // MARK: - Chrome

    private var topChrome: some View {
        HStack(alignment: .center, spacing: 12) {
            Button(languageManager.onboardingLanguageToggleTitle) {
                HapticManager.light()
                languageManager.toggleOnboardingLanguage()
            }
            .font(.bodyS)
            .foregroundStyle(Color.textPrimary)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(Color.surfaceWhite)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
            .buttonStyle(ScaleButtonStyle())

            Spacer(minLength: 8)

            Button(L10n.Common.skip) {
                HapticManager.light()
                viewModel.skip()
            }
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(Color.textSecondary)
            .frame(minHeight: 44)
            .buttonStyle(ScaleButtonStyle())
        }
        .padding(.leading, 20)
        .padding(.trailing, 24)
    }

    // MARK: - Hero

    /// Figma 2864:9920 — looping “records everywhere” GIF converted to MP4.
    private var loopingHero: some View {
        VideoPlayerView(player: player, videoGravity: .resizeAspectFill)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .accessibilityHidden(true)
            .opacity(showHero ? 1 : 0)
            .animation(
                reduceMotion ? .none : .spring(response: 0.55, dampingFraction: 0.78),
                value: showHero
            )
    }

    // MARK: - Copy

    private var textSection: some View {
        VStack(alignment: .leading, spacing: Layout.titleSubtitleSpacing) {
            Text(L10n.Onboarding.StopSearching.title)
                .font(.displayXL)
                .fontWeight(.bold)
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Text(L10n.Onboarding.StopSearching.subtitle)
                .bodyLStyle()
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Layout.textInset)
        .padding(.top, Layout.heroToText)
        .opacity(showText ? 1 : 0)
        .offset(y: showText ? 0 : 16)
        .animation(
            reduceMotion ? .none : .spring(response: 0.55, dampingFraction: 0.85),
            value: showText
        )
    }

    // MARK: - Animation

    @MainActor
    private func runAnimationSequence() async {
        setupLoopingPlayer()

        guard !reduceMotion else {
            showHero = true
            showText = true
            showButton = true
            return
        }
        try? await Task.sleep(for: .milliseconds(80))
        showHero = true
        try? await Task.sleep(for: .milliseconds(280))
        showText = true
        try? await Task.sleep(for: .milliseconds(180))
        showButton = true
    }

    private func setupLoopingPlayer() {
        player.isMuted = true
        let shouldLoop = !reduceMotion
        Task.detached(priority: .userInitiated) {
            guard let url = Self.videoURL() else { return }
            let item = AVPlayerItem(url: url)
            await MainActor.run {
                if shouldLoop {
                    self.looper = AVPlayerLooper(player: self.player, templateItem: item)
                    self.player.play()
                } else {
                    self.player.replaceCurrentItem(with: item)
                    self.player.pause()
                }
            }
        }
    }

    private nonisolated static func videoURL() -> URL? {
        if let url = Bundle.main.url(forResource: "StopSearchingVideo", withExtension: "mp4") {
            return url
        }
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("StopSearchingVideo.mp4")
        if FileManager.default.fileExists(atPath: tmp.path) { return tmp }
        guard let data = NSDataAsset(name: "StopSearchingVideo")?.data,
              (try? data.write(to: tmp)) != nil else { return nil }
        return tmp
    }
}

#Preview {
    OnboardingStopSearchingStep(viewModel: OnboardingViewModel())
        .environment(LanguageManager.shared)
        .background(Color.backgroundPrimary)
}
