import Foundation
import SwiftUI

/// Every deck and every finished round, persisted as JSON in Documents. No
/// account, no server, no network for any of the game itself. The only thing
/// that ever touches the network is the optional AI deck generator, and that
/// is a single request that sends a sentence and gets words back.
@MainActor
final class DeckStore: ObservableObject {
    @Published private(set) var custom: [Deck] = []
    @Published private(set) var rounds: [RoundResult] = []

    var all: [Deck] { custom.sorted { $0.createdAt > $1.createdAt } + Deck.builtIns }

    private let decksURL: URL
    private let roundsURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        decksURL = docs.appendingPathComponent("decks.json")
        roundsURL = docs.appendingPathComponent("rounds.json")
        custom = (try? JSONDecoder().decode([Deck].self, from: Data(contentsOf: decksURL))) ?? []
        rounds = (try? JSONDecoder().decode([RoundResult].self, from: Data(contentsOf: roundsURL))) ?? []
    }

    func deck(id: UUID) -> Deck? { all.first { $0.id == id } }

    func add(_ deck: Deck) {
        custom.removeAll { $0.id == deck.id }
        custom.append(deck)
        persistDecks()
    }

    func update(_ deck: Deck) {
        guard let i = custom.firstIndex(where: { $0.id == deck.id }) else { return }
        custom[i] = deck
        persistDecks()
    }

    func delete(_ deck: Deck) {
        custom.removeAll { $0.id == deck.id }
        persistDecks()
    }

    func record(_ result: RoundResult) {
        rounds.insert(result, at: 0)
        rounds = Array(rounds.prefix(200))
        if let data = try? JSONEncoder().encode(rounds) { try? data.write(to: roundsURL, options: .atomic) }
    }

    var bestScore: Int { rounds.map(\.score).max() ?? 0 }

    private func persistDecks() {
        if let data = try? JSONEncoder().encode(custom) { try? data.write(to: decksURL, options: .atomic) }
    }
}
