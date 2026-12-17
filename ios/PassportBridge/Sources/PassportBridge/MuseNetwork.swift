import Foundation

/// Why a network call failed, without any text that could carry a URL, a
/// header or a credential.
public enum MuseNetworkError: Error, Equatable, Sendable {
    case dns, timeout, tls, connect, io
    /// The WebSocket upgrade was refused with this HTTP status.
    case webSocketHTTP(Int)
}

public protocol MuseSocket: Sendable {
    func send(_ data: Data) async throws
    /// The next binary message; throws once the connection has ended.
    func receive() async throws -> Data
    func close()
}

/// The app's system networking, behind a seam so the bridge is testable.
public protocol MuseNetwork: Sendable {
    func http(_ method: String, _ url: URL, headers: [String: String], body: Data?) async throws -> (status: Int, body: Data)
    func openWebSocket(_ url: URL, headers: [String: String]) async throws -> any MuseSocket
}

/// A failure of the Muse connection, with text that is safe to display.
enum BridgeFailure: Error, Equatable {
    /// The account binding or authorization is gone; retrying cannot help.
    case permanent(String)
    case transient(String)
}

struct TimedOut: Error {}

/// A credential-free description of why a connection stage failed.
func failureReason(_ error: Error, language: BridgeLanguage = .preferred) -> String {
    switch error {
    case let BridgeFailure.permanent(text), let BridgeFailure.transient(text): return text
    case is TimedOut:
        return language.text("Timed out waiting for Muse", "等待 Muse 响应超时", "Muse の応答を待ってタイムアウトしました")
    case MuseNetworkError.dns:
        return language.text("The domain name did not resolve. Check the network and VPN rules for Muse Passport.", "域名解析失败，请检查 Muse Passport 的网络及 VPN 设置", "名前解決に失敗しました。Muse Passport の通信と VPN 設定を確認してください")
    case MuseNetworkError.timeout:
        return language.text("The network request timed out. Check the network and VPN rules for Muse Passport.", "网络请求超时，请检查 Muse Passport 的网络及 VPN 设置", "通信がタイムアウトしました。Muse Passport の通信と VPN 設定を確認してください")
    case MuseNetworkError.tls:
        return language.text("The TLS connection failed. Check the phone's clock and the VPN settings.", "TLS 安全连接失败，请检查手机时间及 VPN 设置", "TLS 接続に失敗しました。スマホの時刻と VPN 設定を確認してください")
    case MuseNetworkError.connect:
        return language.text("The network connection failed. Check the network and VPN rules for Muse Passport.", "无法建立网络连接，请检查 Muse Passport 的网络及 VPN 设置", "通信を確立できません。Muse Passport の通信と VPN 設定を確認してください")
    case MuseNetworkError.io:
        return language.text("The network transfer broke off. Check the network and VPN rules for Muse Passport.", "网络传输中断，请检查 Muse Passport 的网络及 VPN 设置", "通信が中断しました。Muse Passport の通信と VPN 設定を確認してください")
    case let MuseNetworkError.webSocketHTTP(status): return "Muse WebSocket HTTP \(status)"
    default:
        return language.text("Unexpected connection protocol (\(type(of: error)))",
                             "连接协议异常 (\(type(of: error)))", "接続プロトコルの異常 (\(type(of: error)))")
    }
}
