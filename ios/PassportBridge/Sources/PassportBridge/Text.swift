import Foundation

/// The languages this app and the Passport screen speak. English is the
/// default and the fallback; Chinese and Japanese keep the wording those users
/// expect.
public enum BridgeLanguage: String, Sendable, CaseIterable {
    case en, zh, ja

    /// The first preferred system language this build has text for.
    public static var preferred: BridgeLanguage {
        BridgeLanguage(preferredTags: Locale.preferredLanguages)
    }

    public init(preferredTags: [String]) {
        for tag in preferredTags {
            switch tag.split(separator: "-").first.map({ $0.lowercased() }) ?? "" {
            case "zh": self = .zh; return
            case "ja": self = .ja; return
            case "en": self = .en; return
            default: continue
            }
        }
        self = .en
    }

    /// Picks the text for this language. All three stay at the call site.
    public func text(_ en: String, _ zh: String, _ ja: String) -> String {
        switch self {
        case .en: return en
        case .zh: return zh
        case .ja: return ja
        }
    }
}

/// The text for the system language, for call sites outside the bridge.
public func localized(_ en: String, _ zh: String, _ ja: String) -> String {
    BridgeLanguage.preferred.text(en, zh, ja)
}
