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
            VStack(alignment: .leading, spacing: 18) {
                Text("Describe the deck")
                    .font(.title2.weight(.heavy)).foregroundStyle(Theme.ink)
                TextField("e.g. things only our house would understand", text: $prompt, axis: .vertical)
                    .focused($focused)
                    .lineLimit(2...4)
                    .font(.title3)
                    .padding(16)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityIdentifier("generate.prompt")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ideas, id: \.self) { idea in
                            Button(idea) { prompt = idea }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(Theme.card, in: Capsule())
                        }
                    }
                }

                if let error {
                    Text(error).font(.subheadline).foregroundStyle(Theme.hot)
                }

                Spacer()

                Button {
                    Task { await generate() }
                } label: {
                    HStack {
                        if working { ProgressView().tint(Theme.stage) } else { Image(systemName: "sparkles") }
                        Text(working ? "Writing your deck…" : "Make the deck")
                    }
                }
                .buttonStyle(StageButtonStyle(tint: Theme.sun))
                .foregroundStyle(Theme.stage)
                .disabled(working || prompt.trimmingCharacters(in: .whitespaces).count < 3)
                .accessibilityIdentifier("generate.go")
            }
            .padding(20)
            .background(Theme.stage.ignoresSafeArea())
            .navigationTitle("AI deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } } }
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
