import SwiftUI

struct OnboardingStopSearchingStep: View {
    @ObservedObject var viewModel: OnboardingViewModel
    @Environment(LanguageManager.self) private var languageManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showHero = false
    @State private var showText = false
    @State private var showButton = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                scatteredRecordsHero
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                topChrome
            }

            textSection

            OnboardingContinueButton(action: viewModel.advance)
                .opacity(showButton ? 1 : 0)
                .offset(y: showButton ? 0 : 24)
                .animation(
                    reduceMotion ? .none : .spring(response: 0.55, dampingFraction: 0.85),
                    value: showButton
                )
        }
        .task { await runAnimationSequence() }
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
            .padding(.horizontal, 16)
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
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - Hero

    /// Figma 2864:9919 — scattered folder names as the “records everywhere” art.
    /// English labels stay as illustration (they are file-location names, not UI copy).
    private var scatteredRecordsHero: some View {
        VStack(alignment: .leading, spacing: 0) {
            scatteredWord("Screenshots", opacity: 0.22)
            scatteredWord("Shoebox", opacity: 0.35)
            HStack(spacing: 8) {
                Image(systemName: "arrow.right")
                    .font(.displayArt)
                Text("Notes")
                    .font(.displayArt)
                    .lineLimit(1)
            }
            .foregroundStyle(Color.accent)
            .padding(.vertical, 4)
            scatteredWord("Downloads", opacity: 0.45)
            scatteredWord("Glovebox", opacity: 0.32)
            scatteredWord("Email", opacity: 0.20)
        }
        .padding(.leading, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .clipped()
        .accessibilityHidden(true)
        .scaleEffect(showHero ? 1 : 0.96)
        .opacity(showHero ? 1 : 0)
        .animation(
            reduceMotion ? .none : .spring(response: 0.55, dampingFraction: 0.78),
            value: showHero
        )
    }

    private func scatteredWord(_ text: String, opacity: Double) -> some View {
        Text(text)
            .font(.displayArt)
            .foregroundStyle(Color.accent.opacity(opacity))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }

    // MARK: - Copy

    private var textSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.Onboarding.StopSearching.title)
                .font(.displayL)
                .foregroundStyle(Color.textPrimary)

            Text(L10n.Onboarding.StopSearching.subtitle)
                .font(.bodyL)
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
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
}

#Preview {
    OnboardingStopSearchingStep(viewModel: OnboardingViewModel())
        .environment(LanguageManager.shared)
        .background(Color.backgroundPrimary)
}
