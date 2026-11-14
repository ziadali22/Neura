import SwiftUI
import L10n_swift

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case romanian = "ro"
    case arabic = "ar"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english: return "English"
        case .romanian: return "Română"
        case .arabic: return "العربية"
        }
    }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    var layoutDirection: LayoutDirection {
        self == .arabic ? .rightToLeft : .leftToRight
    }
}

@Observable
final class LanguageManager {
    static let shared = LanguageManager()

    var currentLanguage: AppLanguage = .english

    private init() {
        let stored = UserDefaults.standard.string(forKey: "app_language") ?? "en"
        let language = AppLanguage(rawValue: stored) ?? .english
        currentLanguage = language
        L10n_swift.L10n.shared.language = language.rawValue
    }

    var locale: Locale {
        currentLanguage.locale
    }

    var layoutDirection: LayoutDirection {
        currentLanguage.layoutDirection
    }

    /// SF Symbol for a back/dismiss button. Flips to `chevron.forward` in Arabic (RTL).
    var backChevronSymbol: String {
        currentLanguage == .arabic ? "chevron.forward" : "chevron.backward"
    }

    func setLanguage(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: "app_language")
        currentLanguage = language
        L10n_swift.L10n.shared.language = language.rawValue
    }

    /// First-screen control: English ↔ Romanian only. Leftover Arabic becomes English.
    var onboardingLanguageToggleTitle: String {
        currentLanguage == .english
            ? L10n.Onboarding.Language.switchToRomanian
            : L10n.Onboarding.Language.switchToEnglish
    }

    func toggleOnboardingLanguage() {
        if currentLanguage == .romanian {
            setLanguage(.english)
        } else if currentLanguage == .english {
            setLanguage(.romanian)
        } else {
            setLanguage(.english)
        }
    }
}
