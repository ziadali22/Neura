import SwiftUI

struct OnboardingReadyStep: View {
    @ObservedObject var viewModel: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var title: String {
        viewModel.readyDisplayName.isEmpty
            ? L10n.Onboarding.Ready.genericTitle
            : L10n.Onboarding.Ready.title(viewModel.readyDisplayName)
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)

            Text(title)
                .font(.displayL)
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)

            Spacer(minLength: 24)

            Image("FileCard")
                .resizable()
                .scaledToFit()
                .padding(.horizontal, 40)
                .accessibilityHidden(true)
                .scaleEffect(appeared ? 1 : 0.92)
                .opacity(appeared ? 1 : 0)

            Spacer(minLength: 32)
        }
        .task {
            withAnimation(reduceMotion ? .none : .spring(response: 0.55, dampingFraction: 0.82)) {
                appeared = true
            }
            if reduceMotion {
                viewModel.advance()
                return
            }
            try? await Task.sleep(for: .milliseconds(1600))
            guard !Task.isCancelled else { return }
            viewModel.advance()
        }
    }
}

#Preview {
    OnboardingReadyStep(viewModel: OnboardingViewModel())
        .background(Color.backgroundPrimary)
}
