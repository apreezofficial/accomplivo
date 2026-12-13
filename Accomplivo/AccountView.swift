import SwiftUI
import GoogleSignIn
import Security
import UIKit

enum SessionStore {
    static let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "com.accomplivo.app", kSecAttrAccount as String: "session"]
    static func save(_ token: String) throws {
        SecItemDelete(query as CFDictionary)
        var item = query
        item[kSecValueData as String] = Data(token.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw URLError(.cannotWriteToFile) }
    }
    static func read() -> String? {
        var item = query
        item[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(item as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    static func clear() { SecItemDelete(query as CFDictionary) }
}
enum API {
    static func post(_ path: String, body: [String: String], authenticated: Bool = false) async throws -> Data {
        guard let base = Bundle.main.object(forInfoDictionaryKey: "AccomplivoAPIURL") as? String, let url = URL(string: base), url.scheme == "https", url.host != nil else { throw URLError(.badURL) }
        var request = URLRequest(url: url.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if authenticated {
            guard let token = SessionStore.read() else { throw URLError(.userAuthenticationRequired) }
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        return data
    }
}
struct AccountView: View {
    @State private var signedIn = SessionStore.read() != nil
    @State private var busy = false
    @State private var status = ""
    struct Token: Decodable { let token: String }
    var body: some View {
        Section { DisclosureGroup("Account") {
            if signedIn {
                Button("Sign out", role: .destructive) { Task {
                    busy = true; defer { busy = false }
                    do {
                        _ = try await API.post("logout", body: [:], authenticated: true)
                        SessionStore.clear(); GIDSignIn.sharedInstance.signOut(); signedIn = false; status = ""
                    } catch { status = "Could not sign out online. Try again when connected." }
                } }.disabled(busy)
            } else {
                Text("Guest mode").foregroundStyle(.secondary)
                Button("Continue with Google") { Task { await signIn() } }.disabled(busy)
            }
            if !status.isEmpty { Text(status).font(.footnote) }
        } }
    }
    @MainActor private func signIn() async {
        busy = true; defer { busy = false }
        do {
            guard let client = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String, client.hasSuffix(".apps.googleusercontent.com"),
                  let server = Bundle.main.object(forInfoDictionaryKey: "GIDServerClientID") as? String, server.hasSuffix(".apps.googleusercontent.com"),
                  let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive }),
                  let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { status = "Google Sign-In is not configured."; return }
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: client, serverClientID: server)
            var presenter = root
            while let next = presenter.presentedViewController { presenter = next }
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter)
            guard let id = result.user.idToken?.tokenString else { throw URLError(.userAuthenticationRequired) }
            let data = try await API.post("auth/google", body: ["id_token": id])
            try SessionStore.save(JSONDecoder().decode(Token.self, from: data).token)
            signedIn = true; status = ""
        } catch { status = "Sign-in failed. Check your connection and configuration." }
    }
}
