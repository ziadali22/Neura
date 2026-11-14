import SwiftUI

struct OnboardingWelcomeStep: View {
    @ObservedObject var viewModel: OnboardingViewModel
    @State private var loadingProvider: AuthProvider?

    enum AuthProvider { case apple, google }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Logo
            Image(.logo)
                .resizable()
                .renderingMode(.original)
                .aspectRatio(contentMode: .fit)
                .frame(width: 120, height: 120)
                .accessibilityHidden(true)

            Spacer()
            Spacer()

            // Bottom content
            VStack(spacing: 0) {
                // Title + subtitle
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.Onboarding.Welcome.title)
                        .font(.displayL)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)

                    Text(L10n.Onboarding.Welcome.subtitle)
                        .font(.bodyL)
                        .foregroundStyle(.white.opacity(0.8))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.bottom, 32)

                // Buttons
                VStack(spacing: 12) {
                    Button {
                        loadingProvider = .apple
                        viewModel.signInWithApple()
                    } label: {
                        HStack(spacing: 8) {
                            if loadingProvider == .apple && viewModel.isSigningIn {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "apple.logo")
                                    .font(.system(size: 20, weight: .medium))
                                Text(L10n.Onboarding.Welcome.continueApple)
                                    .font(.buttonL)
                            }
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color.surfaceDark)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .disabled(viewModel.isSigningIn)
                    .accessibilityLabel(L10n.Onboarding.Welcome.continueApple)

                    Button {
                        loadingProvider = .google
                        viewModel.signInWithGoogle()
                    } label: {
                        HStack(spacing: 8) {
                            if loadingProvider == .google && viewModel.isSigningIn {
                                ProgressView().tint(Color.textPrimary)
                            } else {
                                Image(.googleIcon)
                                    .resizable()
                                    .frame(width: 20, height: 20)
                                Text(L10n.Onboarding.Welcome.continueGoogle)
                                    .font(.buttonL)
                                    .foregroundStyle(Color.textPrimary)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .disabled(viewModel.isSigningIn)
                    .accessibilityLabel(L10n.Onboarding.Welcome.continueGoogle)

                    // Error message
                    if let error = viewModel.authError {
                        Text(error)
                            .font(.captionS)
                            .foregroundStyle(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)

                // Footer
                HStack(spacing: 6) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 11))
                    Text(L10n.Onboarding.Welcome.encrypted)
                        .font(.captionS)
                }
                .foregroundStyle(.white.opacity(0.85))
                .padding(.top, 24)
                .padding(.bottom, 24)
            }
        }
    }
}

#Preview {
    ZStack {
        LinearGradient(
            colors: [Color(hex: "FFBD82"), Color(hex: "FF7040"), Color(hex: "D6391A")],
            startPoint: .topTrailing, endPoint: .bottomLeading
        )
        .ignoresSafeArea()
        OnboardingWelcomeStep(viewModel: OnboardingViewModel())
    }
}
