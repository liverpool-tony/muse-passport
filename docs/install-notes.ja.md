# Passport 実機導入ガイド（日本語）

公式ファームウェアの Phone Bridge 構成をビルドして ESP32-C3 の Passport に書き込み、
iPhone のコンパニオン App と公式 Muse App で動かすまでの手順。開発中に踏んだ落とし穴も
まとめてある。環境依存の識別子は伏せてある（`<TEAM_ID>` など）。

## 1. 前提

- Xcode（iOS SDK とライセンス承諾が必要）と Apple ID。無料の Personal Team で動くが、
  プロビジョニングは **7日で失効**するので、そのつど再ビルド・再インストールになる。
- ESP-IDF v5 以降（v6.0.1 で確認）と `cmake` / `ninja`。IDF は Python 3.10 以上を要求する。
- iPhone は USB 接続済みでデベロッパモード ON。Passport は書き込み時のみ USB 接続。

## 2. 署名の準備（最初の罠）

Apple Development 証明書は WWDR の **G3** 中間証明書で発行される。手元に G1 しか無いと
`security find-identity` が 0 件になり、`codesign` が `errSecInternalComponent` で落ちる。
Xcode で証明書を作っただけでは解決しない。

```sh
curl -O https://www.apple.com/certificateauthority/AppleWWDRCAG3.cer
security import AppleWWDRCAG3.cer -k ~/Library/Keychains/login.keychain-db
security find-identity -v -p codesigning   # "1 valid identities found" になれば OK
```

## 3. ビルド

ファームウェア（Phone Bridge 構成）:

```sh
cd esp32
. /path/to/esp-idf/export.sh
idf.py -B build-muse-folotoy-passport-ble build
```

iOS 実機向け。上流の `DEVELOPMENT_TEAM` を書き換えず、引数で上書きする:

```sh
xcodebuild -project ios/MusePassport/MusePassport.xcodeproj -scheme MusePassport \
  -configuration Debug -destination "id=<UDID>" -derivedDataPath /tmp/passport-dd \
  -allowProvisioningUpdates \
  DEVELOPMENT_TEAM=<TEAM_ID> PRODUCT_BUNDLE_IDENTIFIER=<your.bundle.id> build
```

このプロジェクトに entitlements ファイルは無いので、Bundle ID の上書きは安全。
インストールと起動:

```sh
xcrun devicectl device install app --device <UDID> <path>/MusePassport.app
xcrun devicectl device process launch --device <UDID> --terminate-existing <your.bundle.id>
```

## 4. 書き込み

esptool v5 では、グローバルオプション（`--chip` / `--port` / `-b` / `--before` / `--after`）は
**サブコマンドより前**に置く。`--flash-mode` などはサブコマンド側。

```sh
python -m esptool --chip esp32c3 --port /dev/cu.usbmodemXXXX -b 460800 \
  --before default-reset --after hard-reset write-flash \
  --flash-mode dio --flash-size keep --flash-freq 80m \
  0x0     build-muse-folotoy-passport-ble/bootloader/bootloader.bin \
  0x10000 build-muse-folotoy-passport-ble/partition_table/partition-table.bin \
  0x1d000 build-muse-folotoy-passport-ble/ota_data_initial.bin \
  0x20000 build-muse-folotoy-passport-ble/muse-gadget.bin
```

NVS と製造パーティションには触れないので、シリアル番号・BLE 名・アカウント連携・
SDK token は引き継がれる。書き込み前にフラッシュ全体を吸い出しておくと安心:

```sh
python -m esptool --chip esp32c3 --port /dev/cu.usbmodemXXXX -b 460800 \
  --before default-reset --after no-reset read-flash 0 0x800000 stock-8mb.bin
```

## 5. iPhone 側の導入

1. 初回起動時に「アプリを検証」を求められる。企業・大学 Wi-Fi（eduroam など）は Apple の
   検証通信を遮り、スピナーが終わらないことがある。モバイル通信で実行すると通る。
2. **SDK token は任意ではない**。設定アプリ（`AIPassportIntl`）は token が無いと
   「このガジェットには SDK トークンがありません」で接続を拒否する。出荷時に別アカウントの
   token が残っていると「無効なものです」で弾かれる。
   [gadgets.muse.ai/settings/sdk-tokens](https://gadgets.muse.ai/settings/sdk-tokens) で
   自分の `mgst_…` を作り、コンパニオン App の「SDK token を設定」から入れる（端末は再起動する）。
3. アカウント連携は公式アプリで行う。**ブリッジと公式アプリは排他**なので、連携中は
   コンパニオン App の「ブリッジ」を OFF にする。連携が終わったら ON に戻す。
4. 「Passport はまだ Muse App で連携されていません」は BLE 断ではなく、端末が
   `access_token` を空で返しているだけ（`Bridge.swift` の `receivedCredentials` で設定される）。

## 6. BLE の契約

| 用途 | UUID | 定義 |
| --- | --- | --- |
| アドバタイズ / 設定 | `7FDD3D1C-38EA-46CF-8B46-314ECF5F240C` | `esp32/main/ble_server.c` |
| ブリッジ service | `4D757365-0010-4000-8000-6A6F6C6C7900` | `esp32/main/phone_bridge.c` |
| rx / tx | `4D757365-0011-…` / `-0012-…` | 同上 |

`esp32/components/muse/muse_ble.c` の `4d757365-000X` は端末内コマンド用の別系統で、
コンパニオン App が使うのは `phone_bridge.c` 側。`CONFIG_MUSE_PHONE_BRIDGE=1` が前提。

## 7. フォント（日本語表示）

- 中国語フォント `passport_font_16.c`: 16,220 グリフ（ASCII + GB2312 + Big5）、約 1.08 MB。
- 日本語フォント `passport_font_16_ja.c`: 620 グリフ（かな + UI 漢字 + 中国語側に無い JIS 第1水準）、
  約 40 KB。
- 日本語フォントの `.fallback` を中国語フォントへ、中国語フォントを Montserrat へ繋いでいる。
  JIS 第1水準 2,965 字のうち 2,638 字は中国語フォントが供給するので、自前で持つ必要はない。
- 第2水準まで入れたくなったら、中国語を消すのではなく **Big5 を外して GB2312 を残す**のが次の一手。

## 8. 音声

- 既定では iPhone の TTS が返信を読み上げる。`SpeechPlayer.swift` が返信の言語に合わせて
  声を選ぶ（かながあれば `ja-JP`、無ければ UI 言語 → `zh-CN` → `en-US`）。
- 品質は premium → enhanced → compact の順で自動選択。設定画面から個別に選ぶこともできる。
- **Siri の声はサードパーティに非公開**。`speechVoices()` に現れず、指定しても非 Siri 音声へ
  フォールバックする。Siri に近いのは Kyoko / Otoya のプレミアム
  （設定 › アクセシビリティ › 読み上げコンテンツ › 声）。
- クラウド TTS（Volcengine / Doubao）は中国語音声のみ。日本語の返信はクラウドに送らない。

## 9. トラブルシュート

| 症状 | 原因と対処 |
| --- | --- |
| `find-identity` が 0 件 / `errSecInternalComponent` | WWDR G3 が未導入（§2） |
| 「アプリを検証」が終わらない | 検証通信が遮断されている。モバイル通信で再実行、それでも駄目なら再起動 |
| 設定アプリが「SDK トークンがありません」 | token 未設定（§5-2） |
| 設定アプリが「SDK トークンが無効」 | 別アカウントの token が残存。削除して自分の token を入れる |
| 公式アプリで端末が見つからない | ブリッジが ON のまま。OFF にしてから追加する |
| 返信の文字が豆腐（□） | フォント被覆外。`passport_font_16_ja_symbols.txt` に追記して再生成（§7） |
| 7日後にアプリが起動しない | 無料プロビジョニングの失効。再ビルド・再インストール |

## 10. ホストテスト

```sh
cd esp32 && python3 -m unittest discover -s tests -p 'test_*.py'
```
