import SwiftUI

struct OnboardingReadyStep: View {
    @ObservedObject var viewModel: OnboardingViewModel

    var body: some View {
        Color.clear.onAppear { viewModel.advance() }
    }
}

#Preview {
    OnboardingReadyStep(viewModel: OnboardingViewModel())
}
