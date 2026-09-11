import SwiftUI

@main
struct PartyDeckApp: App {
    @StateObject private var store = DeckStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .tint(Theme.sun)
        }
    }
}
