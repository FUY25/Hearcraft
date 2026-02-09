import Foundation

enum AppConfig {
    private static let tokenEndpointKey = "HEARCRAFT_TOKEN_ENDPOINT"

    static var tokenEndpoint: URL? {
        if let value = Bundle.main.object(forInfoDictionaryKey: tokenEndpointKey) as? String,
           let url = URL(string: value) {
            return url
        }

        return URL(string: "http://localhost:8787/token")
    }
}
