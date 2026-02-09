import Foundation

@MainActor
final class TokenService {
    static let shared = TokenService()

    private init() {}

    func fetchToken() async throws -> String {
        guard let endpoint = AppConfig.tokenEndpoint else {
            throw TokenError.invalidEndpoint
        }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw TokenError.invalidResponse
        }

        let decoded = try JSONDecoder().decode(TokenResponse.self, from: data)
        return decoded.token
    }
}

private struct TokenResponse: Decodable {
    let token: String
}

enum TokenError: LocalizedError {
    case invalidEndpoint
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidEndpoint:
            return "Token endpoint is not configured"
        case .invalidResponse:
            return "Token endpoint returned an invalid response"
        }
    }
}
