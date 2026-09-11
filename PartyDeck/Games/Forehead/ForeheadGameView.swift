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
            (flash ?? Theme.stage).ignoresSafeArea()
                .animation(.easeOut(duration: 0.25), value: flash)

            switch phase {
            case .countdown(let n):
                countdown(n)
            case .playing:
                playing
            case .done:
                results
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear(perform: begin)
        .onDisappear(perform: teardown)
    }

    // MARK: - Phases

    private func countdown(_ n: Int) -> some View {
        VStack(spacing: 18) {
            Text("Phone on your forehead")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white.opacity(0.85))
            Text("\(n)")
                .font(.system(size: 160, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            Text("Tilt DOWN for correct  ·  tilt UP to pass")
                .font(.headline)
                .foregroundStyle(.white.opacity(0.7))
        }
        .multilineTextAlignment(.center)
        .padding(30)
    }

    private var playing: some View {
        VStack {
            HStack {
                Text("\(correct.count)")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .monospacedDigit()
                Spacer()
                Text("\(remaining)")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(remaining <= 10 ? Theme.hot : .white.opacity(0.9))
                    .monospacedDigit()
            }
            .padding(.horizontal, 28)
            .padding(.top, 14)

            Spacer()

            Text(index < cards.count ? cards[index] : "")
                .font(.system(size: 88, weight: .black, design: .rounded))
                .minimumScaleFactor(0.3)
                .lineLimit(3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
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
                    .buttonStyle(StageButtonStyle(tint: .white.opacity(0.18)))
                Button { resolve(.correct) } label: { Label("Got it", systemImage: "arrow.down") }
                    .buttonStyle(StageButtonStyle(tint: Theme.go.opacity(0.85)))
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 22)
        }
    }

    private var results: some View {
        VStack(spacing: 16) {
            Text("\(correct.count)")
                .font(.system(size: 120, weight: .black, design: .rounded))
                .foregroundStyle(.white)
            Text(correct.count == 1 ? "correct" : "correct")
                .font(.title3.weight(.bold)).foregroundStyle(.white.opacity(0.7))

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(correct, id: \.self) { Text("✓  \($0)").foregroundStyle(.white) }
                    ForEach(passed, id: \.self) { Text("→  \($0)").foregroundStyle(.white.opacity(0.5)) }
                }
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 40)
            }
            .frame(maxHeight: 220)

            HStack(spacing: 14) {
                Button("Done") { onExit() }
                    .buttonStyle(StageButtonStyle(tint: .white.opacity(0.18)))
                Button("Play again") { restart() }
                    .buttonStyle(StageButtonStyle(tint: Theme.go.opacity(0.85)))
            }
            .padding(.horizontal, 28)
        }
        .padding(.top, 30)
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
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(tint, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}
