import AVFoundation
import SwiftUI

/// The forehead game. Hold the phone on your forehead facing the room; the
/// room describes the word; tilt down when you get it, tilt up to pass.
///
/// Three phases: a countdown so the phone is on the forehead before the first
/// card, the round itself, and a results screen. The word is drawn huge and
/// rotated for landscape, because the phone is sideways on someone's head.
struct ForeheadGameView: View {
    let deck: Deck
    var seconds: Int = 60
    var onFinished: (RoundResult) -> Void
    var onExit: () -> Void

    @StateObject private var tilt = TiltDetector()
    @State private var phase: Phase = .countdown(3)
    @State private var cards: [String] = []
    @State private var index = 0
    @State private var correct: [String] = []
    @State private var passed: [String] = []
    @State private var remaining = 0
    @State private var flash: Color? = nil
    @State private var timer: Timer?

    private enum Phase: Equatable { case countdown(Int), playing, done }

    var body: some View {
        ZStack {
            PaintedSky(horizonAt: 0.86, showGround: false)
            // A whole-screen wash on correct/pass so the room sees the result
            // from across the couch, not only the player.
            (flash ?? .clear).ignoresSafeArea()
                .animation(.easeOut(duration: 0.25), value: flash)

            switch phase {
            case .countdown(let n):
                countdown(n)
            case .playing:
                playing
            case .done:
                results
            }

            // Quit from anywhere: a small x, top-left, no confirmation. A party
            // does not wait for a timer to run out because someone picked the
            // wrong deck. Hidden on the results screen, which has Done.
            if phase != .done {
                VStack {
                    HStack {
                        Button { onExit() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.inkDeep)
                                .frame(width: 40, height: 40)
                                .background(Theme.cream.opacity(0.9), in: Circle())
                        }
                        .accessibilityLabel("Quit round")
                        .accessibilityIdentifier("quitRound")
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    Spacer()
                }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear(perform: begin)
        .onDisappear(perform: teardown)
    }

    // MARK: - Phases

    private func countdown(_ n: Int) -> some View {
        VStack(spacing: 22) {
            Text("PHONE ON YOUR FOREHEAD")
                .font(Theme.display(22))
                .foregroundStyle(Theme.cream)
                .shadow(color: Theme.inkDeep.opacity(0.5), radius: 0, x: 1.5, y: 1.5)
            Sticker(tilt: -3, padding: 10) {
                Text("\(n)")
                    .font(Theme.display(150))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
                    .frame(minWidth: 150)
            }
            Text("tilt DOWN for correct  ·  tilt UP to pass")
                .font(Theme.body(16, .semibold))
                .foregroundStyle(Theme.cream.opacity(0.9))
        }
        .multilineTextAlignment(.center)
        .padding(30)
    }

    private var playing: some View {
        VStack {
            HStack {
                Spacer().frame(width: 52)   // room for the quit button
                Text("\(correct.count)")
                    .font(Theme.display(34))
                    .foregroundStyle(Theme.cream)
                    .monospacedDigit()
                Spacer()
                Text("\(remaining)")
                    .font(Theme.display(34))
                    .foregroundStyle(remaining <= 10 ? Theme.hot : Theme.cream)
                    .monospacedDigit()
            }
            .shadow(color: Theme.inkDeep.opacity(0.5), radius: 0, x: 1.5, y: 1.5)
            .padding(.horizontal, 28)
            .padding(.top, 16)

            Spacer()

            // The word on its own sticker, like the reference's lettering.
            Sticker(tilt: index.isMultiple(of: 2) ? -2.5 : 2, padding: 22) {
                Text(index < cards.count ? cards[index].uppercased() : "")
                    .font(Theme.display(76))
                    .minimumScaleFactor(0.3)
                    .lineLimit(3)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 24)
            .id(index)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .opacity))
            .accessibilityIdentifier("foreheadCard")

            Spacer()

            // Big invisible-ish tap targets as a fallback for a phone with no
            // motion sensor (the Simulator) or a player who just wants buttons.
            HStack(spacing: 14) {
                Button { resolve(.pass) } label: { Label("Pass", systemImage: "arrow.up") }
                    .buttonStyle(StageButtonStyle(tint: Theme.cream.opacity(0.85), ink: Theme.inkDeep))
                Button { resolve(.correct) } label: { Label("Got it", systemImage: "arrow.down") }
                    .buttonStyle(StageButtonStyle(tint: Theme.go, ink: Theme.cream))
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 22)
        }
    }

    private var results: some View {
        VStack(spacing: 16) {
            Sticker(tilt: -3, padding: 8) {
                VStack(spacing: -10) {
                    Text("\(correct.count)")
                        .font(Theme.display(120))
                        .foregroundStyle(Theme.ink)
                    Text("CORRECT")
                        .font(Theme.display(22))
                        .foregroundStyle(Theme.ink.opacity(0.8))
                }
                .frame(minWidth: 180)
            }
            .padding(.bottom, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(correct, id: \.self) { Text("✓  \($0)").foregroundStyle(Theme.inkDeep) }
                    ForEach(passed, id: \.self) { Text("→  \($0)").foregroundStyle(Theme.inkDeep.opacity(0.5)) }
                }
                .font(Theme.body(17, .semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            .frame(maxHeight: 220)
            .panel()
            .padding(.horizontal, 28)

            HStack(spacing: 14) {
                Button("Done") { onExit() }
                    .buttonStyle(StageButtonStyle(tint: Theme.cream.opacity(0.85), ink: Theme.inkDeep))
                Button("Play again") { restart() }
                    .buttonStyle(StageButtonStyle(tint: Theme.go, ink: Theme.cream))
            }
            .padding(.horizontal, 28)
        }
        .padding(.top, 40)
    }

    // MARK: - Round lifecycle

    private func begin() {
        cards = deck.dealt()
        index = 0
        correct = []
        passed = []
        remaining = seconds
        phase = .countdown(3)
        UIApplication.shared.isIdleTimerDisabled = true

        tilt.onTilt = { [self] kind in resolve(kind) }
        tilt.start()

        // Countdown, then the round clock, on one timer.
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in tick() }
        }
    }

    private func tick() {
        switch phase {
        case .countdown(let n):
            if n > 1 {
                withAnimation { phase = .countdown(n - 1) }
                Sound.tick()
            } else {
                withAnimation { phase = .playing }
                Sound.go()
            }
        case .playing:
            remaining -= 1
            if remaining <= 5 && remaining > 0 { Sound.tick() }
            if remaining <= 0 { finish() }
        case .done:
            break
        }
    }

    private func resolve(_ kind: TiltDetector.Tilt) {
        guard phase == .playing, index < cards.count else { return }
        let card = cards[index]
        switch kind {
        case .correct:
            correct.append(card)
            Sound.correct()
            flash = Theme.go
        case .pass:
            passed.append(card)
            Sound.pass()
            flash = Theme.hot
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { flash = nil }
        withAnimation(.snappy(duration: 0.25)) { index += 1 }
        if index >= cards.count { finish() }
    }

    private func finish() {
        guard phase != .done else { return }
        timer?.invalidate()
        tilt.stop()
        withAnimation { phase = .done }
        Sound.end()
        onFinished(RoundResult(deckTitle: deck.title, deckEmoji: deck.emoji,
                               correct: correct, passed: passed, seconds: seconds))
    }

    private func restart() { begin() }

    private func teardown() {
        timer?.invalidate()
        tilt.stop()
        UIApplication.shared.isIdleTimerDisabled = false
    }
}

struct StageButtonStyle: ButtonStyle {
    var tint: Color
    var ink: Color = .white
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.display(21))
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(tint, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}
