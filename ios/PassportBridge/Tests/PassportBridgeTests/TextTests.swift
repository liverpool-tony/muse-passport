import Foundation
import Testing
@testable import PassportBridge

/// Language selection for the app and the bridge status text.
struct TextTests {
    @Test func chineseSystemLanguagePicksChinese() {
        #expect(BridgeLanguage(preferredTags: ["zh-Hans-CN", "en-US"]) == .zh)
        #expect(BridgeLanguage(preferredTags: ["zh-Hant-TW"]) == .zh)
        #expect(BridgeLanguage(preferredTags: ["zh"]) == .zh)
    }

    @Test func japaneseSystemLanguagePicksJapanese() {
        #expect(BridgeLanguage(preferredTags: ["ja-JP", "en-US"]) == .ja)
        #expect(BridgeLanguage(preferredTags: ["ja"]) == .ja)
        #expect(BridgeLanguage(preferredTags: ["en-GB", "ja-JP"]) == .en)
    }

    @Test func englishAndOtherLanguagesFallBackToEnglish() {
        #expect(BridgeLanguage(preferredTags: ["en-GB"]) == .en)
        #expect(BridgeLanguage(preferredTags: ["ko-KR", "de-DE"]) == .en)
        #expect(BridgeLanguage(preferredTags: []) == .en)
        // A region tag that merely starts with the letters stays English.
        #expect(BridgeLanguage(preferredTags: ["zhe"]) == .en)
        #expect(BridgeLanguage(preferredTags: ["jam"]) == .en)
    }

    @Test func textKeepsThreeLanguagesAtTheCallSite() {
        #expect(BridgeLanguage.en.text("On", "开启", "オン") == "On")
        #expect(BridgeLanguage.zh.text("On", "开启", "オン") == "开启")
        #expect(BridgeLanguage.ja.text("On", "开启", "オン") == "オン")
        #expect(BridgeLanguage.allCases.count == 3)
    }

    @Test func englishStateCarriesNoAsianText() {
        let english = BridgeState(language: .en)
        for line in [english.status, english.sdkSettingsStatus] {
            #expect(line.unicodeScalars.allSatisfy { !(0x3040...0x30FF).contains($0.value) }, "\(line)")
            #expect(line.unicodeScalars.allSatisfy { !(0x4E00...0x9FFF).contains($0.value) }, "\(line)")
        }
        #expect(BridgeState(language: .zh).status.contains("蓝牙已连接"))
        #expect(BridgeState(language: .ja).status.contains("Bluetooth"))
        #expect(BridgeState().language == BridgeLanguage.preferred)
    }

    @Test func failureReasonsFollowTheLanguage() {
        #expect(failureReason(MuseNetworkError.dns, language: .en).hasPrefix("The domain name"))
        #expect(failureReason(MuseNetworkError.dns, language: .zh).contains("域名解析失败"))
        #expect(failureReason(MuseNetworkError.dns, language: .ja).contains("名前解決"))
        #expect(failureReason(MuseNetworkError.tls, language: .en).hasPrefix("The TLS connection"))
        // A bridge failure already carries text in the chosen language.
        #expect(failureReason(BridgeFailure.transient("as is"), language: .en) == "as is")
        #expect(failureReason(TimedOut(), language: .ja) == "Muse の応答を待ってタイムアウトしました")
    }

    @Test func cloudSpeechFailuresFollowTheLanguage() {
        let english = cloudSpeechFailureDescription(CloudSpeechRequestFailure.http(403), language: .en)
        #expect(english.hasPrefix("HTTP 403"))
        #expect(english.unicodeScalars.allSatisfy { !(0x4E00...0x9FFF).contains($0.value) })
        #expect(cloudSpeechFailureDescription(CloudSpeechRequestFailure.configuration, language: .zh)
            .contains("请检查密钥"))
        #expect(cloudSpeechFailureDescription(CloudSpeechRequestFailure.configuration, language: .ja)
            .contains("確認してください"))
    }

    @Test func japaneseStatusUsesJapanese() {
        #expect(BridgeState(language: .ja).sdkSettingsStatus.contains("SDK token"))
        #expect(BridgeState(language: .ja).status.contains("認証情報"))
    }
}
