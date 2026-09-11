import Foundation

/// The one network call in the app: a sentence in, a deck out. Runs on Jack's
/// Supabase project as the generate-deck function; the model key stays
/// server-side and the publishable key below is designed to ship in clients.
enum DeckAPI {
    private static let url = URL(string: "https://hkakpvfytmuqpjympmwx.supabase.co/functions/v1/generate-deck")!
    private static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhrYWtwdmZ5dG11cXBqeW1wbXd4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODIwODY3NDAsImV4cCI6MjA5NzY2Mjc0MH0.KNp-vhs3we0xYCTR_L-QRd67YyX0-v0Bmqr8aa80zD4"

    struct Generated: Decodable { let title: String; let emoji: String; let cards: [String] }

    enum APIError: LocalizedError {
        case rateLimited, unavailable, bad
        var errorDescription: String? {
            switch self {
            case .rateLimited: return "Easy there. Twenty decks an hour is the limit."
            case .unavailable: return "The deck writer is taking a break. Try again in a minute."
            case .bad: return "That theme did not produce a usable deck. Try wording it differently."
            }
        }
    }

    static func generate(prompt: String, count: Int = 30) async throws -> Generated {
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 40
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["prompt": prompt, "count": count])
        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        switch code {
        case 200: break
        case 429: throw APIError.rateLimited
        case 503, 502, 500: throw APIError.unavailable
        default: throw APIError.bad
        }
        guard let g = try? JSONDecoder().decode(Generated.self, from: data), g.cards.count >= 5 else { throw APIError.bad }
        return g
    }
}
