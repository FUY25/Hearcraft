import Foundation

struct GeminiTextService {
    let apiKey: String
    let model: String

    func generateContent(prompt: String) async throws -> String {
        guard let url = URL(string: "\(Constants.API.geminiBaseURL)/models/\(model):generateContent?key=\(apiKey)") else {
            throw GeminiTextError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = GenerateContentRequest(
            contents: [
                Content(role: "user", parts: [Part(text: prompt)])
            ],
            generationConfig: GenerationConfig(temperature: 0.2, maxOutputTokens: 2048)
        )

        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            let bodyText = String(data: data, encoding: .utf8)
            throw GeminiTextError.httpError(statusCode: statusCode, body: bodyText)
        }

        let decoded = try JSONDecoder().decode(GenerateContentResponse.self, from: data)
        guard let text = decoded.candidates.first?.content.parts.first?.text else {
            throw GeminiTextError.missingText
        }

        return text
    }
}

private struct GenerateContentRequest: Encodable {
    let contents: [Content]
    let generationConfig: GenerationConfig
}

private struct Content: Encodable {
    let role: String
    let parts: [Part]
}

private struct Part: Encodable {
    let text: String
}

private struct GenerationConfig: Encodable {
    let temperature: Double
    let maxOutputTokens: Int
}

private struct GenerateContentResponse: Decodable {
    let candidates: [Candidate]
}

private struct Candidate: Decodable {
    let content: ResponseContent
}

private struct ResponseContent: Decodable {
    let parts: [ResponsePart]
}

private struct ResponsePart: Decodable {
    let text: String?
}

enum GeminiTextError: LocalizedError {
    case invalidURL
    case httpError(statusCode: Int, body: String?)
    case missingText

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid Gemini text API URL"
        case .httpError(let statusCode, let body):
            if let body, !body.isEmpty {
                let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
                let preview = trimmed.count > 400 ? String(trimmed.prefix(400)) + "…" : trimmed
                return "Gemini text API request failed (HTTP \(statusCode)): \(preview)"
            }
            return "Gemini text API request failed (HTTP \(statusCode))"
        case .missingText:
            return "Gemini text API returned no text"
        }
    }
}
