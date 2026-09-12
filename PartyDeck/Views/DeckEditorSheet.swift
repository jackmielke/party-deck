import SwiftUI

/// Make or edit a deck: a name, an emoji, and one card per line. Cards are
/// edited as plain text on purpose - pasting a list from anywhere just works,
/// and a party is not the moment for a per-row UI.
struct DeckEditorSheet: View {
    var editing: Deck? = nil

    @EnvironmentObject private var store: DeckStore
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var emoji = "🎉"
    @State private var text = ""
    @FocusState private var focused: Bool

    private var cards: [String] {
        text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
    private var canSave: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty && cards.count >= 5 }

    var body: some View {
        NavigationStack {
            ZStack {
                PaintedSky(showGround: false)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 12) {
                            TextField("🎉", text: $emoji)
                                .font(.system(size: 30))
                                .multilineTextAlignment(.center)
                                .frame(width: 64, height: 56)
                                .panel()
                                .onChange(of: emoji) { _, v in if v.count > 2 { emoji = String(v.prefix(2)) } }
                            TextField(text: $title, prompt: Text("Deck name").foregroundStyle(Theme.inkDeep.opacity(0.45))) { EmptyView() }
                                .font(Theme.display(22))
                                .foregroundStyle(Theme.inkDeep)
                                .padding(.horizontal, 16).frame(height: 56)
                                .panel()
                        }

                        Text("CARDS  ·  one per line  ·  \(cards.count) so far, 5 minimum")
                            .font(Theme.body(13, .bold)).foregroundStyle(Theme.cream)
                            .shadow(color: Theme.inkDeep.opacity(0.5), radius: 0, x: 1, y: 1)
                        TextEditor(text: $text)
                            .focused($focused)
                            .scrollContentBackground(.hidden)
                            .font(Theme.body(17))
                            .foregroundStyle(Theme.inkDeep)
                            .frame(minHeight: 260)
                            .padding(12)
                            .panel()
                            .accessibilityIdentifier("deck.editor.cards")
                    }
                    .padding(20)
                }
            }
            .navigationTitle(editing == nil ? "New deck" : "Edit deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() }.foregroundStyle(Theme.cream) }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { save() }.fontWeight(.bold).foregroundStyle(Theme.cream).disabled(!canSave)
                }
            }
            .onAppear {
                if let editing {
                    title = editing.title; emoji = editing.emoji; text = editing.cards.joined(separator: "\n")
                } else {
                    focused = false
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        if var deck = editing {
            deck.title = title.trimmingCharacters(in: .whitespaces)
            deck.emoji = emoji
            deck.cards = cards
            store.update(deck)
        } else {
            store.add(Deck(title: title.trimmingCharacters(in: .whitespaces), emoji: emoji,
                           blurb: "Made by you", cards: cards))
        }
        Haptics.success()
        dismiss()
    }
}
