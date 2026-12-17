import Foundation
import PassportBridge
import Security
import Observation

enum CloudSpeechCatalog {
    static let modelID = "seed-tts-2.0"
    static let custom = "__custom__"
    static let defaultVoiceID = "ICL_uranus_zh_female_keainvsheng_tob"
    static let previousDefaultVoiceID = "zh_female_vv_uranus_bigtts"
    static let models: [(id: String, name: String)] = [
        (modelID, localized("Doubao TTS 2.0", "豆包语音合成 2.0", "Doubao TTS 2.0")),
        ("seed-tts-1.0", localized("Doubao TTS 1.0", "豆包语音合成 1.0", "Doubao TTS 1.0")),
    ]
    // Current TTS catalog: https://docs.volcengine.com/docs/DoubaoVoice/Tonelist-1
    static let voices: [(id: String, name: String)] = [
        (defaultVoiceID, localized("Cute Girl · default", "可爱女生 · 默认", "Cute Girl · 既定")),
        ("ICL_uranus_zh_female_tiaopigongzhu_tob", localized("Playful Princess · female", "调皮公主 · 女声", "Playful Princess · 女性")),
        ("zh_female_vv_uranus_bigtts", localized("Vivi 2.0 · female", "Vivi 2.0 · 女声", "Vivi 2.0 · 女性")),
        ("zh_female_liuchangnv_uranus_bigtts", localized("Fluent Voice · female", "流畅女声 · 女声", "Fluent Voice · 女性")),
        ("zh_male_ruyayichen_uranus_bigtts", localized("Refined Yichen · male", "儒雅逸辰 · 男声", "Refined Yichen · 男性")),
        ("zh_male_dayi_uranus_bigtts", localized("Dayi · male", "大壹 · 男声", "Dayi · 男性")),
    ]
    static func voices(for resource: String) -> [(id: String, name: String)] {
        switch resource {
        case modelID: voices
        case "seed-tts-1.0": [
            ("zh_male_lanxiaoyang_mars_bigtts", localized("Mellow Bao · male", "懒音绵宝 · 男声", "Mellow Bao · 男性")),
            ("zh_male_dongmanhaimian_mars_bigtts", localized("Bright Moe · male", "亮嗓萌仔 · 男声", "Bright Moe · 男性")),
            ("zh_female_tianmeitaozi_mars_bigtts", localized("Sweet Peach · female", "甜美桃子 · 女声", "Sweet Peach · 女性")),
        ]
        default: []
        }
    }
    static func initialVoice(resource: String, saved: String, migrateDefault: Bool) -> String {
        if resource == modelID && (saved.isEmpty || (migrateDefault && saved == previousDefaultVoiceID)) {
            return defaultVoiceID
        }
        if resource == modelID {
            switch saved {
            case "ICL_zh_female_keainvsheng_tob": return defaultVoiceID
            case "ICL_zh_female_tiaopigongzhu_tob": return "ICL_uranus_zh_female_tiaopigongzhu_tob"
            case "zh_female_santongyongns_saturn_bigtts": return "zh_female_liuchangnv_uranus_bigtts"
            case "zh_male_ruyayichen_saturn_bigtts": return "zh_male_ruyayichen_uranus_bigtts"
            case "zh_male_dayi_saturn_bigtts": return "zh_male_dayi_uranus_bigtts"
            default: break
            }
        }
        return saved
    }
}

@MainActor @Observable
final class SpeechSettings {
    static let shared = SpeechSettings()
    var cloud = UserDefaults.standard.bool(forKey: "speech.cloud")
    var legacy = UserDefaults.standard.bool(forKey: "speech.legacy")
    var appID = UserDefaults.standard.string(forKey: "speech.appID") ?? ""
    var resource = UserDefaults.standard.string(forKey: "speech.resource") ?? "seed-tts-2.0"
    var voice = UserDefaults.standard.string(forKey: "speech.voice") ?? ""
    private(set) var hasSecret = false
    private(set) var status = ""
    private let service = "io.github.falkowing.musepassport.tts"
    init() {
        let prefs = UserDefaults.standard
        let initial = CloudSpeechCatalog.initialVoice(resource: resource, saved: voice,
            migrateDefault: !prefs.bool(forKey: "speech.cartoonDefault"))
        if initial != voice { voice = initial; prefs.set(initial, forKey: "speech.voice") }
        prefs.set(true, forKey: "speech.cartoonDefault")
        hasSecret = (try? secret())?.isEmpty == false
    }
    var configured: Bool { hasSecret && !resource.isEmpty && !voice.isEmpty && (!legacy || !appID.isEmpty) }
    var useCloud: Bool { cloud && configured }
    var sourceDescription: String {
        useCloud ? localized("Cloud TTS · Volcengine/Doubao", "云端 TTS · 火山／豆包", "クラウド TTS · Volcengine／Doubao") : cloud ? localized("Phone TTS (cloud setup incomplete)", "本机 TTS（云端配置未完成）", "端末の TTS（クラウド設定が未完了）") : localized("Phone TTS", "本机 TTS", "端末の TTS")
    }
    func secret() throws -> String {
        var query = keyQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let code = SecItemCopyMatching(query as CFDictionary, &item)
        if code == errSecItemNotFound { return "" }
        guard code == errSecSuccess, let bytes = item as? Data, let value = String(data: bytes, encoding: .utf8) else {
            throw NSError(domain: "SpeechKeychain", code: Int(code))
        }
        return value
    }
    private var keyQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
         kSecAttrAccount as String: "volcengine"]
    }
    func save(cloud: Bool, legacy: Bool, appID: String, resource: String, voice: String, secret: String) -> Bool {
        let secret = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        if legacy != self.legacy && hasSecret && secret.isEmpty {
            status = localized("Fill in the matching key when switching authentication", "切换鉴权方式时，请填写对应密钥", "認証方式を切り替えたら、対応するキーを入力してください"); return false
        }
        if !secret.isEmpty {
            let attributes: [String: Any] = [kSecValueData as String: Data(secret.utf8),
                kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
            var code = SecItemUpdate(keyQuery as CFDictionary, attributes as CFDictionary)
            if code == errSecItemNotFound { code = SecItemAdd(keyQuery.merging(attributes) { _, new in new } as CFDictionary, nil) }
            guard code == errSecSuccess else { status = localized("The key could not be stored safely. Try again.", "无法安全保存密钥，请重试", "キーを安全に保存できません。再試行してください"); return false }
        }
        hasSecret = (try? self.secret())?.isEmpty == false
        self.cloud = cloud; self.legacy = legacy
        self.appID = appID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.resource = resource.trimmingCharacters(in: .whitespacesAndNewlines)
        self.voice = voice.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefs = UserDefaults.standard
        prefs.set(cloud, forKey: "speech.cloud"); prefs.set(legacy, forKey: "speech.legacy")
        prefs.set(self.appID, forKey: "speech.appID")
        prefs.set(self.resource, forKey: "speech.resource")
        prefs.set(self.voice, forKey: "speech.voice")
        status = cloud && !configured ? localized("Saved. The cloud setup is incomplete, so the phone's TTS is still used.", "已保存，云端配置未完成，仍使用本机 TTS", "保存しました。クラウド設定が未完了のため、端末の TTS を使います。") : localized("Saved", "已保存", "保存しました"); return true
    }
    func clearSecret() {
        let code = SecItemDelete(keyQuery as CFDictionary)
        if code == errSecSuccess || code == errSecItemNotFound { hasSecret = false; status = localized("The cloud key was cleared", "已清除云端密钥", "クラウドのキーを削除しました") }
        else { status = localized("The key could not be cleared. Try again.", "无法清除密钥，请重试", "キーを削除できません。再試行してください") }
    }
}
