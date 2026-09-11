import SwiftUI

/// Games on top, decks below. Games are the app's structure: every game is a
/// module that takes a Deck, so adding one later is a new folder under Games,
/// a row here, and nothing else. Decks are shared across all of them.
struct HomeView: View {
    @EnvironmentObject private var store: DeckStore
    @State private var pickingFor: Game?
    @State private var playing: (game: Game, deck: Deck)?
    @State private var editing: Deck?
    @State private var creating = false
    @State private var generating = false

    enum Game: String, Identifiable, CaseIterable {
        case forehead
        var id: String { rawValue }
        var title: String { "Forehead" }
        var blurb: String { "Phone on your head. Friends describe. You guess. Tilt to score." }
        var emoji: String { "🙃" }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header
                    gamesSection
                    decksSection
                    if !store.rounds.isEmpty { recentSection }
                }
                .padding(20)
            }
            .background(Theme.stage.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .preferredColorScheme(.dark)
        .sheet(item: $pickingFor) { game in
            DeckPickerSheet(title: "Pick a deck for \(game.title)") { deck in
                pickingFor = nil
                playing = (game, deck)
            }
        }
        .fullScreenCover(isPresented: Binding(get: { playing != nil }, set: { if !$0 { playing = nil } })) {
            if let playing {
                ForeheadGameView(deck: playing.deck,
                                 onFinished: { store.record($0) },
                                 onExit: { self.playing = nil })
            }
        }
        .sheet(isPresented: $creating) { DeckEditorSheet() }
        .sheet(item: $editing) { DeckEditorSheet(editing: $0) }
        .sheet(isPresented: $generating) { GenerateDeckSheet() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Party Deck")
                .font(.system(size: 40, weight: .black, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("one phone. everyone plays.")
                .font(.headline)
                .foregroundStyle(Theme.muted)
        }
        .padding(.top, 8)
    }

    private var gamesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Games")
            ForEach(Game.allCases) { game in
                Button { pickingFor = game } label: {
                    HStack(spacing: 16) {
                        Text(game.emoji).font(.system(size: 44))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(game.title).font(.title2.weight(.heavy)).foregroundStyle(Theme.ink)
                            Text(game.blurb).font(.subheadline).foregroundStyle(Theme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Image(systemName: "play.fill").font(.title2).foregroundStyle(Theme.sun)
                    }
                    .padding(18)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("game.\(game.rawValue)")
            }
            Text("More games soon. They all use your decks.")
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private var decksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle("Decks")
                Spacer()
                Button { generating = true } label: {
                    Label("AI deck", systemImage: "sparkles")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.stage)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Theme.sun, in: Capsule())
                }
                .buttonStyle(.plain)
                Button { creating = true } label: {
                    Image(systemName: "plus")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 34, height: 34)
                        .background(Theme.card, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("New deck")
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(store.all) { deck in
                    DeckCard(deck: deck)
                        .contextMenu {
                            if !deck.isBuiltIn {
                                Button { editing = deck } label: { Label("Edit", systemImage: "pencil") }
                                Button(role: .destructive) { store.delete(deck) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                }
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Recent rounds")
            ForEach(store.rounds.prefix(5)) { r in
                HStack {
                    Text(r.deckEmoji)
                    Text(r.deckTitle).foregroundStyle(Theme.ink)
                    Spacer()
                    Text("\(r.score)").font(.headline.weight(.heavy)).foregroundStyle(Theme.sun)
                }
                .padding(14)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    private func sectionTitle(_ s: String) -> some View {
        Text(s).font(.title3.weight(.heavy)).foregroundStyle(Theme.ink)
    }
}

struct DeckCard: View {
    let deck: Deck
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(deck.emoji).font(.system(size: 34))
            Text(deck.title).font(.headline.weight(.heavy)).foregroundStyle(Theme.ink).lineLimit(2)
            Text("\(deck.cards.count) cards").font(.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if !deck.isBuiltIn {
                Text("YOURS").font(.caption2.weight(.heavy)).foregroundStyle(Theme.stage)
                    .padding(.horizontal, 7).padding(.vertical, 4)
                    .background(Theme.sun, in: Capsule()).padding(10)
            }
        }
    }
}

struct DeckPickerSheet: View {
    let title: String
    var onPick: (Deck) -> Void
    @EnvironmentObject private var store: DeckStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(store.all) { deck in
                        Button { onPick(deck) } label: { DeckCard(deck: deck) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("deck.\(deck.title)")
                    }
                }
                .padding(20)
            }
            .background(Theme.stage.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } } }
        }
        .preferredColorScheme(.dark)
    }
}
