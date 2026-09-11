import SwiftUI

/// Games on top, decks below, all of it on the painted sky. Games are the
/// app's structure: every game is a module that takes a Deck, so adding one
/// later is a new folder under Games, a row here, and nothing else. Decks are
/// shared across all of them.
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
            ZStack {
                PaintedSky()
                ScrollView {
                    VStack(alignment: .leading, spacing: 26) {
                        header
                        gamesSection
                        decksSection
                        if !store.rounds.isEmpty { recentSection }
                    }
                    .padding(20)
                    .padding(.bottom, 60)
                }
            }
            .navigationBarHidden(true)
        }
        .preferredColorScheme(.light)
        .sheet(item: $pickingFor) { game in
            DeckPickerSheet(title: "Pick a deck") { deck in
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
        HStack {
            Spacer()
            Sticker(tilt: -3) {
                VStack(spacing: -4) {
                    Text("PARTY")
                        .font(Theme.display(54, .bold))
                    Text("DECK")
                        .font(Theme.display(54, .bold))
                        .padding(.leading, 26)
                }
                .foregroundStyle(Theme.ink)
                .overlay(alignment: .topLeading) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 22, weight: .light))
                        .foregroundStyle(Theme.ink)
                        .offset(x: -30, y: -14)
                }
            }
            Spacer()
        }
        .padding(.top, 18)
    }

    private var gamesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Games")
            ForEach(Game.allCases) { game in
                Button { pickingFor = game } label: {
                    HStack(spacing: 16) {
                        Text(game.emoji).font(.system(size: 44))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(game.title).font(Theme.display(28)).foregroundStyle(Theme.inkDeep)
                            Text(game.blurb).font(Theme.body(15)).foregroundStyle(Theme.inkDeep.opacity(0.7))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Image(systemName: "play.fill").font(.title2).foregroundStyle(Theme.ink)
                    }
                    .padding(18)
                    .panel()
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("game.\(game.rawValue)")
            }
            Text("More games soon. They all use your decks.")
                .font(Theme.body(13)).foregroundStyle(Theme.cream.opacity(0.9))
                .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
        }
    }

    private var decksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                sectionTitle("Decks")
                Spacer()
                Button { generating = true } label: {
                    Label("AI deck", systemImage: "sparkles")
                        .font(Theme.body(15, .semibold))
                        .foregroundStyle(Theme.cream)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(Theme.ink, in: Capsule())
                }
                .buttonStyle(.plain)
                Button { creating = true } label: {
                    Image(systemName: "plus")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 36, height: 36)
                        .background(Theme.cream, in: Circle())
                        .overlay(Circle().stroke(Theme.ink.opacity(0.4), lineWidth: 1.5))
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
                    Text(r.deckTitle).font(Theme.body(16, .semibold)).foregroundStyle(Theme.inkDeep)
                    Spacer()
                    Text("\(r.score)").font(Theme.display(22)).foregroundStyle(Theme.ink)
                }
                .padding(14)
                .panel()
            }
        }
    }

    private func sectionTitle(_ s: String) -> some View {
        Text(s.uppercased())
            .font(Theme.display(22))
            .foregroundStyle(Theme.cream)
            .shadow(color: Theme.inkDeep.opacity(0.5), radius: 0, x: 1.5, y: 1.5)
    }
}

struct DeckCard: View {
    let deck: Deck
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(deck.emoji).font(.system(size: 34))
            Text(deck.title).font(Theme.display(20)).foregroundStyle(Theme.inkDeep).lineLimit(2)
            Text("\(deck.cards.count) cards").font(Theme.body(13)).foregroundStyle(Theme.inkDeep.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .panel()
        .overlay(alignment: .topTrailing) {
            if !deck.isBuiltIn {
                Text("YOURS").font(Theme.body(11, .bold)).foregroundStyle(Theme.cream)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Theme.ink, in: Capsule()).padding(10)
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
            ZStack {
                PaintedSky(showGround: false)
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
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() }.foregroundStyle(Theme.cream) } }
        }
        .preferredColorScheme(.dark)
    }
}
