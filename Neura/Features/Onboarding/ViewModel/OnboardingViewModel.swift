import SwiftUI
import Combine
import LocalAuthentication
import FirebaseAuth

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var currentStep: OnboardingStep = .stopSearching
    @Published var state = OnboardingState()
    @Published var direction: Int = 1
    @Published var isComplete = false

    // Auth
    @Published var isSigningIn = false
    @Published var authError: String?
    private var isReturningUser = false

    // HealthKit
    @Published var healthKitStatus: HealthKitStatus = .notRequested
    @Published var healthKitData: HealthKitData?

    private let healthKitService = HealthKitService()

    enum HealthKitStatus { case notRequested, requesting, authorized, denied, unavailable }

    // MARK: - Progress

    var progress: Double {
        let tracked = OnboardingStep.progressTracked
        guard let idx = tracked.firstIndex(of: currentStep) else { return 0 }
        return Double(idx + 1) / Double(tracked.count)
    }

    /// First token of the typed/provider name, or empty when none is set.
    var readyDisplayName: String {
        state.name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })
            .first
            .map(String.init) ?? ""
    }

    // MARK: - Navigation

    /// Moves to the next step via the primary CTA (Continue / grant a permission).
    func advance() {
        trackStepCompleted(via: .continue)
        performAdvance()
    }

    /// Moves to the next step via a skip action (top-bar Skip, or an in-step "Not now").
    func skip() {
        trackStepCompleted(via: .skip)
        performAdvance()
    }

    private func performAdvance() {
        direction = 1
        guard let next = currentStep.next else {
            finalize()
            return
        }
        animateStepChange { currentStep = next }
    }

    func goBack() {
        direction = -1
        animateStepChange { currentStep = currentStep.previous }
    }

    private func animateStepChange(_ update: () -> Void) {
        if UIAccessibility.isReduceMotionEnabled {
            update()
        } else {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85), update)
        }
    }

    // MARK: - Analytics

    private enum CompletionMethod: String {
        case `continue`, skip
    }

    /// Fires `onboarding_V{appVersion}_{screen}_completed` for the step being left.
    private func trackStepCompleted(via method: CompletionMethod) {
        guard let screen = currentStep.analyticsScreenNumber else { return }
        let version = AnalyticsManager.shared.appVersion
        AnalyticsManager.shared.track(
            "onboarding_V\(version)_\(screen)_completed",
            properties: ["via": method.rawValue]
        )
    }

    // MARK: - HealthKit

    func requestHealthKit() {
        Task {
            healthKitStatus = .requesting
            let result = await healthKitService.requestAuthorization()
            switch result {
            case .success:
                let data = await healthKitService.fetchData()
                healthKitData = data
                healthKitStatus = .authorized
            case .denied:
                healthKitStatus = .denied
            case .unavailable:
                healthKitStatus = .unavailable
            }
            advance()
        }
    }

    // MARK: - Notifications

    /// Requests notification permission for the "Stay updated" step, then advances
    /// regardless of the user's choice. "Not now" calls `skip()` and never prompts.
    func requestNotifications() {
        Task {
            await ProfileNotificationManager.shared.requestAuthorization()
            advance()
        }
    }

    // MARK: - Biometrics

    func requestBiometrics() async {
        _ = await BiometricAuthManager.shared.setBiometricLockEnabled(true)
        advance()
    }

    var biometricLabel: String {
        BiometricAuthManager.shared.biometricLabel
    }

    var biometricIcon: String {
        BiometricAuthManager.shared.biometricIcon
    }

    // MARK: - Auth

    func signInWithApple() {
        guard !isSigningIn else { return }
        isSigningIn = true
        authError = nil
        Task {
            do {
                let providerName = try await AuthService.shared.signInWithApple()
                applyProviderName(providerName)
                await checkReturningUser()
                if isReturningUser {
                    finalize()
                } else {
                    AnalyticsManager.shared.track(.signUpCompleted, properties: ["method": "apple"])
                    advance()
                }
            } catch {
                if !isCancellation(error) { authError = error.localizedDescription }
            }
            isSigningIn = false
        }
    }

    func signInWithGoogle() {
        guard !isSigningIn else { return }
        isSigningIn = true
        authError = nil
        Task {
            do {
                let providerName = try await AuthService.shared.signInWithGoogle()
                applyProviderName(providerName)
                await checkReturningUser()
                if isReturningUser {
                    finalize()
                } else {
                    AnalyticsManager.shared.track(.signUpCompleted, properties: ["method": "google"])
                    advance()
                }
            } catch {
                if !isCancellation(error) { authError = error.localizedDescription }
            }
            isSigningIn = false
        }
    }

    /// Pre-fills the profile name with the name supplied by Sign in with Apple/Google so the
    /// user is never required to re-enter it (App Review 4 / Sign in with Apple). Only fills
    /// when the provider gave a name and the user hasn't already typed one.
    private func applyProviderName(_ name: String?) {
        guard let name, !name.isEmpty,
              state.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        state.name = name
    }

    private func checkReturningUser() async {
        guard let uid = AuthService.shared.currentUser?.uid else { return }
        isReturningUser = await AuthService.shared.hasExistingCloudData(uid: uid)
    }

    private func isCancellation(_ error: Error) -> Bool {
        let nsError = error as NSError
        // ASAuthorizationError.canceled = 1001
        // GIDSignInError.canceled = -5
        return (nsError.domain == "com.apple.AuthenticationServices.AuthorizationError" && nsError.code == 1001)
            || (nsError.domain == "com.google.GIDSignIn" && nsError.code == -5)
    }

    // MARK: - Complete

    func finalize() {
        saveProfile()
        AnalyticsManager.shared.trackOnboardingCompleted()
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        withAnimation(.easeInOut(duration: 0.4)) { isComplete = true }
    }

    private func saveProfile() {
        // Returning users already have their profile in the cloud; skip overwriting
        // so performInitialRestore can write the real data without conflict.
        guard !isReturningUser else { return }

        let dob = state.dateOfBirth.map {
            $0.formatted(.dateTime.day().month(.wide).year())
        } ?? ""

        let contact: String
        switch (state.emergencyContactName.isEmpty, state.emergencyContactPhone.isEmpty) {
        case (true, true):   contact = ""
        case (false, true):  contact = state.emergencyContactName
        case (true, false):  contact = state.emergencyContactPhone
        case (false, false): contact = "\(state.emergencyContactName) · \(state.emergencyContactPhone)"
        }

        let gender = state.gender?.rawValue ?? healthKitData?.biologicalSex ?? ""

        let generalData = HealthProfile.GeneralData(
            fullName: state.name,
            dateOfBirth: dob,
            gender: gender,
            height: healthKitData?.height ?? "",
            weight: healthKitData?.weight ?? "",
            bloodType: state.bloodType?.rawValue ?? "",
            insuranceStatus: "",
            myPhoneNumber: "",
            emergencyContactName: state.emergencyContactName,
            emergencyContactNumber: state.emergencyContactPhone
        )

        var profile = HealthProfile.default
        profile.generalData = generalData

        func fill(_ text: String, section keyword: String) {
            let entries = text.components(separatedBy: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .map { HealthProfile.HealthSection.Entry(text: $0) }
            guard !entries.isEmpty,
                  let idx = profile.sections.firstIndex(where: { $0.title.lowercased().contains(keyword) }) else { return }
            profile.sections[idx].entries = entries
        }

        fill(state.medications, section: "medication")
        fill(state.allergies,   section: "allerg")
        fill(state.conditions,  section: "condition")

        // Onboarding always sets up the primary account owner's own profile —
        // stored under the default space, same as HealthProfileViewModel.
        let profiles: [UUID: HealthProfile] = [ActiveSpaceManager.defaultSpaceID: profile]
        if let data = try? JSONEncoder().encode(profiles) {
            UserDefaults.standard.set(data, forKey: "health_profiles_by_space")
        }
        // Upload to Firestore so a future reinstall + relogin restores it
        // (and hasExistingCloudData detects this user as returning).
        SyncQueueManager.shared.enqueueProfileUpload(profiles)

        // Persist selected medical areas
        let areas = state.medicalAreas.map(\.rawValue)
        if let data = try? JSONEncoder().encode(areas) {
            UserDefaults.standard.set(data, forKey: "onboarding_medical_areas")
        }

        // Persist card background
        state.cardBackground.save()

        // Persist location and upload preferences so they restore on reinstall.
        UserLocationStore.save(city: state.city, country: state.country, medicalAreas: areas)
    }
}
