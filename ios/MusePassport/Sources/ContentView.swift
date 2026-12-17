import PassportBridge
import SwiftUI

struct ContentView: View {
    @Bindable var companion: Companion
    @State private var editingToken = false
    @State private var confirmingClear = false
    @State private var confirmingRemoval = false
    @Bindable private var speechSettings = SpeechSettings.shared

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(companion.status).font(.headline)
                    if companion.accessoryName != nil {
                        Toggle(localized("Bridge", "桥接", "ブリッジ"), isOn: $companion.bridgeEnabled)
                    }
                } header: {
                    Text(localized("Connection", "连接状态", "接続状態"))
                } footer: {
                    if companion.accessoryName != nil {
                        Text(companion.bridgeEnabled
                             ? localized("Keep Bluetooth and cellular data on; this keeps working while the phone is locked. Turn the bridge off before using the official Muse app's device settings or before connecting from another phone.", "保持蓝牙和手机网络开启，锁屏后仍可使用。要在官方 Muse App 里设置设备或换手机使用时，先关闭桥接。", "Bluetooth とモバイル通信を保ってください。画面ロック中も使えます。公式 Muse App で端末を設定するときや別のスマホで使うときは、先にブリッジを切ってください。")
                             : localized("The bridge is off, so the Passport can be connected from the official Muse app or another phone.", "桥接已关闭，Passport 可以被官方 Muse App 或其他手机连接。", "ブリッジは切です。公式 Muse App や別のスマホから Passport に接続できます。"))
                    }
                }

                Section(localized("Your Passport", "你的 Passport", "お使いの Passport")) {
                    if let name = companion.accessoryName {
                        LabeledContent(localized("Device", "设备", "機器"), value: name)
                        Button(localized("Remove device", "移除设备", "機器を取り除く"), role: .destructive) { confirmingRemoval = true }
                    } else {
                        Button(localized("Add device", "添加设备", "機器を追加")) { companion.addAccessory() }
                    }
                }

                if let state = companion.bridgeState {
                    Section {
                        Text(state.sdkSettingsStatus)
                        Button(localized("Set SDK token", "设置 SDK token", "SDK token を設定")) { editingToken = true }
                        Button(localized("Clear token", "清除 token", "token を削除"), role: .destructive) { confirmingClear = true }
                    } header: {
                        Text("SDK token")
                    } footer: {
                        Text(localized("A SDK token authorizes Muse developer devices; create one in your gadgets.muse.ai account settings. The Passport restarts after saving or clearing, and keeps its account binding.", "SDK token 用于 Muse 开发者设备授权，可在 gadgets.muse.ai 的账号设置中创建。保存或清除后 Passport 会重启，并保留已有的账号绑定。", "SDK token は Muse の開発者向け端末認証に使います。gadgets.muse.ai のアカウント設定で作成できます。保存または削除の後に Passport は再起動し、既存のアカウント連携は残ります。"))
                    }
                    .disabled(!state.sdkSettingsSupported || state.sdkSettingsPending)
                }

                Section(localized("Spoken replies", "语音回复", "音声の返信")) {
                    Text(localized("By default the phone's own TTS reads Muse's text replies aloud on the Passport. That needs no cloud account and never uploads reply text for synthesis.", "默认使用本机 TTS，将 Muse 的文字回复朗读到 Passport，无需云端账号，也不会为语音合成上传回复文字。", "既定では端末の TTS が Muse の返信を Passport で読み上げます。クラウドのアカウントは不要で、音声合成のために返信文を送信しません。"))
                        .font(.subheadline).foregroundStyle(.secondary)
                    LabeledContent(localized("Voice source", "当前朗读来源", "読み上げ元"), value: speechSettings.sourceDescription)
                    Label(companion.speechPlayer.systemVoiceAvailable ? localized("The phone's voice for this language is ready", "本机对应语言的语音可用", "この言語に対応する端末の音声を利用できます") : localized("No local voice for this language", "未检测到本机对应语言的语音", "この言語に対応する端末の音声が見つかりません"), systemImage: "speaker.wave.2")
                    if !companion.speechPlayer.systemVoiceAvailable {
                        Link(localized("How to add a voice", "下载语音的方法", "音声の追加方法"), destination: URL(string: "https://support.apple.com/111798")!)
                    }
                    if !companion.speechPlayer.availableSystemVoices.isEmpty {
                        Picker(localized("Voice", "音色", "音声"), selection: Binding(
                            get: { companion.speechPlayer.selectedVoiceID },
                            set: { companion.speechPlayer.selectVoice($0) }
                        )) {
                            Text(localized("Best installed", "自动（最佳）", "自動（最良）")).tag(String?.none)
                            ForEach(companion.speechPlayer.availableSystemVoices, id: \.identifier) { voice in
                                Text("\(voice.name) · \(SpeechPlayer.qualityName(voice))").tag(String?.some(voice.identifier))
                            }
                        }
                        Text(localized("Siri voices stay private to Siri, so an app cannot synthesise them. Install a premium voice in Settings › Accessibility › Spoken Content › Voices for the best quality.", "Siri 语音仅供 Siri 使用，第三方应用无法合成。在设置 › 辅助功能 › 朗读内容 › 声音中安装增强语音可获得最佳效果。", "Siri の声は Siri 専用で、アプリからは合成できません。設定 › アクセシビリティ › 読み上げコンテンツ › 声 でプレミアム音声を追加すると最も自然になります。"))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Button(companion.speechPlayer.previewing ? localized("Previewing…", "正在试听…", "試聴中…") : localized("Preview the phone voice", "试听本机语音", "端末の音声を試聴")) {
                        companion.speechPlayer.preview(useCloud: false)
                    }.disabled(companion.speechPlayer.previewing || !companion.speechPlayer.systemVoiceAvailable)
                    NavigationLink(localized("Cloud model setup", "云端模型配置", "クラウドモデル設定")) { CloudSpeechEditor(player: companion.speechPlayer) }
                    Text(localized("The cloud offers more voices and richer delivery. It needs a network connection, may cost money, and sends reply text to Volcengine.", "云端提供更多音色和更丰富的语气表现；需要联网，可能产生服务费用，回复文字会发送给火山引擎。", "クラウドはより多くの音色と豊かな表現を提供します。通信が必要で、利用料がかかる場合があり、返信文は Volcengine に送信されます。"))
                        .font(.footnote).foregroundStyle(.secondary)
                    Text(localized("The phone's TTS is used while the cloud is unconfigured or off, and when the cloud fails before playback starts. A failure after that stops only this reply; the text stays readable.", "云端未配置或未开启时使用本机 TTS；开播前失败也会回退本机。已开播后失败只停止本条，文字仍可阅读。", "クラウドが未設定またはオフのときは端末の TTS を使います。開始前の失敗時も端末に戻ります。開始後の失敗はこの返信だけを止め、文字は読めます。"))
                        .font(.footnote).foregroundStyle(.secondary)
                    if !companion.speechPlayer.status.isEmpty { Text(companion.speechPlayer.status) }
                    Text(localized("The speech switch and volume live in the Passport menu. A short press of OK stops playback; holding OK starts a new recording.", "朗读开关和音量在 Passport 菜单中设置。播放中短按 OK 停止，按住 OK 开始新录音。", "読み上げのオン・オフと音量は Passport のメニューで設定します。再生中に OK を短く押すと停止、押したままにすると新しい録音を始めます。"))
                        .font(.footnote).foregroundStyle(.secondary)
                }

                Section {
                    Label(localized("Hold OK to talk, release to send", "按住 OK 说话，松开发送", "OK を押したまま話し、離すと送信"), systemImage: "1.circle")
                    Label(localized("Press Up or Down to read the transcript and reply", "短按上下键，阅读转录与回复", "上下キーで文字起こしと返信を読む"), systemImage: "2.circle")
                    Label(localized("Hold Down to open the device settings", "长按下键，打开设备设置", "下キー長押しで端末設定を開く"), systemImage: "3.circle")
                } header: {
                    Text(localized("Start talking", "开始对话", "会話を始める"))
                } footer: {
                    Text(localized("For first use, flash the matching firmware, save the SDK token here, then finish account binding and Wi-Fi setup in the official Muse app. Everyday turns use the phone's network.\n\nCommunity project · \(version)",
                                 "首次使用先刷入配套固件，在这里保存 SDK token，再到官方 Muse App 完成账号绑定与 Wi-Fi 初始化。日常对话使用手机网络。\n\n社区项目 · \(version)",
                                 "初回は対応ファームを書き込み、ここで SDK token を保存し、公式 Muse App でアカウント連携と Wi-Fi 初期設定を済ませてください。日常の会話はスマホの回線を使います。\n\nコミュニティプロジェクト · \(version)"))
                }
            }
            .navigationTitle("Muse Passport")
            .sheet(isPresented: $editingToken) { TokenEditor { companion.updateSDKToken($0) } }
            .confirmationDialog(localized("Clear the SDK token?", "清除 SDK token？", "SDK token を削除しますか？"), isPresented: $confirmingClear, titleVisibility: .visible) {
                Button(localized("Clear", "清除", "削除"), role: .destructive) { companion.updateSDKToken(nil) }
            } message: {
                Text(localized("This removes the SDK token from the Passport. Later account binding or authorization renewals may need one again; the existing account binding stays.", "这会移除 Passport 上的 SDK token。后续账号绑定或授权续期可能需要重新设置；已有的账号绑定会保留。", "Passport の SDK token を削除します。今後のアカウント連携や認証更新で再設定が必要になる場合があります。既存のアカウント連携は残ります。"))
            }
            .confirmationDialog(localized("Remove this Passport?", "移除这台 Passport？", "この Passport を取り除きますか？"), isPresented: $confirmingRemoval, titleVisibility: .visible) {
                Button(localized("Remove", "移除", "取り除く"), role: .destructive) { companion.removeAccessory() }
            } message: {
                Text(localized("This also deletes the Bluetooth pairing. The account binding and SDK token on the device are untouched.", "系统会同时删除蓝牙配对。设备上的账号绑定和 SDK token 不受影响。", "Bluetooth のペアリングも削除されます。端末のアカウント連携と SDK token は残ります。"))
            }
        }
    }
}

private struct CloudSpeechEditor: View {
    @Bindable private var settings = SpeechSettings.shared
    @Bindable var player: SpeechPlayer
    @State private var cloud: Bool
    @State private var legacy: Bool
    @State private var appID: String
    @State private var modelChoice: String
    @State private var voiceChoice: String
    @State private var customModel: String
    @State private var customVoice: String
    @State private var secret = ""
    @Environment(\.dismiss) private var dismiss
    init(player: SpeechPlayer) {
        self.player = player
        let settings = SpeechSettings.shared
        _cloud = State(initialValue: settings.cloud)
        _legacy = State(initialValue: settings.legacy)
        _appID = State(initialValue: settings.appID)
        let initialResource = settings.resource.isEmpty ? CloudSpeechCatalog.modelID : settings.resource
        let initialVoice = settings.voice.isEmpty ? CloudSpeechCatalog.voices(for: initialResource).first?.id ?? "" : settings.voice
        _modelChoice = State(initialValue: CloudSpeechCatalog.models.contains(where: { $0.id == initialResource })
                             ? initialResource : CloudSpeechCatalog.custom)
        _voiceChoice = State(initialValue: CloudSpeechCatalog.voices(for: initialResource).contains(where: { $0.id == initialVoice })
                             ? initialVoice : CloudSpeechCatalog.custom)
        _customModel = State(initialValue: initialResource)
        _customVoice = State(initialValue: initialVoice)
    }
    private var resource: String {
        (modelChoice == CloudSpeechCatalog.custom ? customModel : modelChoice).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private var voice: String {
        (voiceChoice == CloudSpeechCatalog.custom ? customVoice : voiceChoice).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private var savedSecret: Bool { settings.hasSecret && legacy == settings.legacy }
    private var canPreview: Bool {
        cloud && (savedSecret || !secret.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!legacy || !appID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) && !resource.isEmpty && !voice.isEmpty
    }
    private func save() -> Bool {
        let saved = settings.save(cloud: cloud, legacy: legacy, appID: appID, resource: resource, voice: voice, secret: secret)
        if saved { secret = "" }
        return saved
    }
    var body: some View {
        Form {
            Section {
                Toggle(localized("Use cloud TTS", "启用云端 TTS", "クラウド TTS を使う"), isOn: $cloud)
            } header: {
                Text(localized("Volcengine / Doubao", "火山引擎／豆包", "Volcengine／Doubao"))
            } footer: {
                Text(cloud ? localized("Once saved the cloud is preferred; the phone's TTS is still used until the setup is complete.", "保存后优先使用云端；配置未完成时仍使用本机 TTS。", "保存後はクラウドを優先します。設定が未完了の間は端末の TTS を使います。") : localized("The phone's TTS is in use. Turn this on to configure a cloud model and voice; turning it off keeps the saved setup.", "当前使用本机 TTS。开启后可配置云端模型和音色，关闭不会删除已保存配置。", "現在は端末の TTS を使用中です。オンにするとクラウドのモデルと音色を設定できます。オフにしても保存済みの設定は残ります。"))
            }
            if cloud {
                Section(localized("Model and voice", "模型与音色", "モデルと音色")) {
                    Picker(localized("Speech model", "语音模型", "音声モデル"), selection: $modelChoice) {
                        ForEach(CloudSpeechCatalog.models, id: \.id) { Text($0.name).tag($0.id) }
                        Text(localized("Custom", "自定义", "カスタム")).tag(CloudSpeechCatalog.custom)
                    }
                    .pickerStyle(.menu)
                    .onChange(of: resource) { _, value in
                        if voiceChoice != CloudSpeechCatalog.custom
                            && !CloudSpeechCatalog.voices(for: value).contains(where: { $0.id == voiceChoice }) {
                            if let first = CloudSpeechCatalog.voices(for: value).first {
                                voiceChoice = first.id
                            } else {
                                customVoice = voiceChoice
                                voiceChoice = CloudSpeechCatalog.custom
                            }
                        }
                    }
                    if modelChoice == CloudSpeechCatalog.custom {
                        TextField(localized("Model resource ID", "模型资源 ID", "モデルのリソース ID"), text: $customModel)
                    }
                    Picker(localized("Voice", "音色", "音色"), selection: $voiceChoice) {
                        ForEach(CloudSpeechCatalog.voices(for: resource), id: \.id) { Text($0.name).tag($0.id) }
                        Text(localized("Custom", "自定义", "カスタム")).tag(CloudSpeechCatalog.custom)
                    }
                    .pickerStyle(.menu)
                    if voiceChoice == CloudSpeechCatalog.custom {
                        TextField(localized("Voice ID", "音色 ID", "音色 ID"), text: $customVoice)
                    }
                    Text(localized("Enable the chosen service in the Volcengine console. A custom voice must match the model resource ID; preview after saving.", "请在火山控制台开通所选服务。自定义音色需与模型资源 ID 匹配，保存后可试听。", "選択したサービスを Volcengine コンソールで有効にしてください。カスタム音色はモデルのリソース ID と一致する必要があります。保存後に試聴できます。"))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                Section(localized("Account", "账号配置", "アカウント")) {
                    Toggle(localized("Use the older App ID / Access Token", "使用旧版 App ID / Access Token", "旧 App ID / Access Token を使う"), isOn: $legacy)
                        .onChange(of: legacy) { _, _ in secret = "" }
                    if legacy { TextField("App ID", text: $appID) }
                    SecureField(savedSecret ? localized("A key is saved; leave blank to keep it", "已保存密钥，留空保持", "キーは保存済み。空欄ならそのまま使います") : legacy ? "Access Token" : "API Key", text: $secret)
                    Text(legacy ? localized("Enter the App ID and Access Token from the older speech console.", "填写旧版语音控制台的 App ID 和 Access Token。", "旧音声コンソールの App ID と Access Token を入力してください。") : localized("Enter the API Key from the current speech console; no App ID is needed.", "填写新版语音控制台的 API Key，无需 App ID。", "新しい音声コンソールの API Key を入力してください。App ID は不要です。"))
                        .font(.footnote).foregroundStyle(.secondary)
                    Button(localized("Clear the saved key", "清除已保存密钥", "保存したキーを削除"), role: .destructive) { settings.clearSecret(); secret = "" }
                        .disabled(!settings.hasSecret)
                }
                .textInputAutocapitalization(.never).autocorrectionDisabled()
            }
            Section {
                if cloud {
                    Button(player.previewing ? localized("Previewing…", "正在试听…", "試聴中…") : localized("Save and preview the cloud voice", "保存并试听云端语音", "保存してクラウド音声を試聴")) {
                        if save() { player.preview(useCloud: true) }
                    }.disabled(player.previewing || !canPreview)
                }
                if !player.status.isEmpty { Text(player.status) }
                if !settings.status.isEmpty { Text(settings.status) }
            } footer: {
                Text(localized("The key stays in the phone's secure storage; reply text is sent to Volcengine for synthesis. The phone's TTS is used while the cloud is unset, off, or failing before playback starts; a failure after that only stops playback and the text stays readable.", "密钥仅安全保存在手机，回复文字会发送给火山合成。未配置、未开启或开播前失败时使用本机 TTS；已开播后失败只停止，文字仍可阅读。", "キーはスマホに安全に保存され、返信文は合成のために Volcengine に送信されます。未設定、未使用、または開始前の失敗では端末の TTS を使います。開始後の失敗は再生だけを止め、文字は読めます。"))
            }
        }
        .navigationTitle(localized("Cloud model setup", "云端模型配置", "クラウドモデル設定")).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button(localized("Save", "保存", "保存")) { if save() { dismiss() } } }
        }
        .onDisappear { secret = "" }
    }
}

/// The token goes straight to the device over the paired, encrypted link; it
/// is never stored or shown again here.
private struct TokenEditor: View {
    let save: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var token = ""

    private var valid: Bool { token.wholeMatch(of: /mgst_[A-Za-z0-9_-]{1,58}/) != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("mgst_…", text: $token)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } footer: {
                    Text(token.isEmpty || valid ? localized("Saved to the Passport over the paired, encrypted Bluetooth link. This app neither stores nor shows the token.", "通过已配对的加密蓝牙连接保存到 Passport。本应用不保存也不回显 token。", "ペアリング済みの暗号化された Bluetooth 接続で Passport に保存します。このアプリは token を保存せず、表示もしません。")
                         : localized("Enter a SDK token that starts with mgst_ and holds at most 63 characters.", "请输入以 mgst_ 开头、最多 63 个字符的 SDK token。", "mgst_ で始まる 63 文字以内の SDK token を入力してください。"))
                }
            }
            .navigationTitle(localized("Set SDK token", "设置 SDK token", "SDK token を設定"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(localized("Cancel", "取消", "キャンセル")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(localized("Save to device", "保存到设备", "端末に保存")) {
                        save(token)
                        token = ""
                        dismiss()
                    }
                    .disabled(!valid)
                }
            }
        }
        .onDisappear { token = "" }
    }
}
