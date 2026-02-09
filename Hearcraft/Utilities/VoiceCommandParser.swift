import Foundation

enum VoiceCommandParser {
    static func normalized(_ text: String) -> String {
        let lower = text.lowercased()
        let filtered = lower.unicodeScalars.map { scalar -> Character in
            if CharacterSet.alphanumerics.contains(scalar) || scalar.properties.isWhitespace {
                return Character(scalar)
            }
            return " "
        }
        let cleaned = String(filtered)
            .split(whereSeparator: { $0 == " " })
            .joined(separator: " ")
        return cleaned
    }

    static func containsPhrase(_ normalizedText: String, phrases: [String]) -> Bool {
        for phrase in phrases {
            let normalizedPhrase = normalized(phrase)
            if normalizedText.contains(normalizedPhrase) {
                return true
            }
        }
        return false
    }

    static func extractNumber(_ text: String) -> Int? {
        let normalizedText = normalized(text)

        for token in normalizedText.split(separator: " ") {
            if let value = Int(token) {
                return value
            }
        }

        let wordMap: [String: Int] = [
            "one": 1,
            "two": 2,
            "three": 3,
            "four": 4,
            "five": 5,
            "six": 6,
            "seven": 7,
            "eight": 8,
            "nine": 9,
            "ten": 10
        ]

        for (word, value) in wordMap {
            if normalizedText.contains(word) {
                return value
            }
        }

        return nil
    }
}
