import Combine
import Foundation

@MainActor
final class APIKeyStore: ObservableObject {
    @Published private(set) var apiKey: String?

    init() {
        apiKey = KeychainService.loadAPIKey()
    }

    var isConfigured: Bool {
        guard let apiKey, !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        return true
    }

    func save(_ key: String) throws {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        try KeychainService.saveAPIKey(trimmed)
        apiKey = trimmed
    }

    func clear() {
        KeychainService.deleteAPIKey()
        apiKey = nil
    }
}
