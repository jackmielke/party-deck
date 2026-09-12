import SwiftUI

/// One sentence in, a deck out. The theme becomes the deck's blurb so it is
/// honest about where it came from, and the result is editable like any other
/// deck - the AI writes the first draft, the room fixes the jokes.
struct GenerateDeckSheet: View {
    @EnvironmentObject private var store: DeckStore
    @Environment(\.dismiss) private var dismiss
    @State private var prompt = ""
    @State private var working = false
    @State private var error: String?
    @FocusState private var focused: Bool

    private let ideas = ["our friend group's inside jokes", "things that happen at a wedding",
                         "2000s pop hits", "Seattle things", "gym personalities", "airport chaos"]

    var body: some View {
        NavigationStack {
            ZStack {
            PaintedSky(showGround: false)
            VStack(alignment: .leading, spacing: 18) {
                Text("DESCRIBE THE DECK")
                    .font(Theme.display(24)).foregroundStyle(Theme.cream)
                    .shadow(color: Theme.inkDeep.opacity(0.5), radius: 0, x: 1.5, y: 1.5)
                TextField(text: $prompt, prompt: Text("e.g. things only our house would understand").foregroundStyle(Theme.inkDeep.opacity(0.45)), axis: .vertical) { EmptyView() }
                    .focused($focused)
                    .lineLimit(2...4)
                    .font(Theme.body(19))
                    .foregroundStyle(Theme.inkDeep)
                    .padding(16)
                    .panel()
                    .accessibilityIdentifier("generate.prompt")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ideas, id: \.self) { idea in
                            Button(idea) { prompt = idea }
                                .font(Theme.body(14, .semibold))
                                .foregroundStyle(Theme.inkDeep)
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(Theme.cream.opacity(0.9), in: Capsule())
                        }
                    }
                }

                if let error {
                    Text(error).font(Theme.body(15, .semibold)).foregroundStyle(Theme.cream)
                        .padding(12).background(Theme.hot, in: RoundedRectangle(cornerRadius: 12))
                }

                Spacer()

                Button {
                    Task { await generate() }
                } label: {
                    HStack {
                        if working { ProgressView().tint(Theme.cream) } else { Image(systemName: "sparkles") }
                        Text(working ? "Writing your deck…" : "Make the deck")
                    }
                }
                .buttonStyle(StageButtonStyle(tint: Theme.ink, ink: Theme.cream))
                .disabled(working || prompt.trimmingCharacters(in: .whitespaces).count < 3)
                .accessibilityIdentifier("generate.go")
            }
            .padding(20)
            }
            .navigationTitle("AI deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() }.foregroundStyle(Theme.cream) } }
            .onAppear { focused = true }
        }
        .preferredColorScheme(.dark)
    }

    private func generate() async {
        working = true
        error = nil
        defer { working = false }
        do {
            let g = try await DeckAPI.generate(prompt: prompt.trimmingCharacters(in: .whitespaces))
            store.add(Deck(title: g.title, emoji: g.emoji, blurb: prompt, cards: g.cards))
            Haptics.success()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
