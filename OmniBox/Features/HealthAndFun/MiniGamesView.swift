import SwiftUI

struct MiniGamesView: View {
    @EnvironmentObject private var lifestyle: LifestyleStore

    var body: some View {
        List {
            NavigationLink { Game2048View() } label: {
                gameRow("2048", subtitle: "Best: \(lifestyle.bestScore2048)", icon: "square.grid.4x3.fill", color: .orange)
            }
            NavigationLink { SnakeGameView() } label: {
                gameRow("Snake", subtitle: "Best: \(lifestyle.bestSnakeScore)", icon: "point.topleft.down.to.point.bottomright.curvepath", color: .green)
            }
            NavigationLink { TicTacToeView() } label: {
                gameRow("Tic-Tac-Toe AI", subtitle: "Unbeatable minimax AI", icon: "xmark.circle.fill", color: .blue)
            }
            NavigationLink { MinesweeperView() } label: {
                gameRow("Minesweeper", subtitle: "8×8 classic • 10 mines", icon: "burst.fill", color: .red)
            }
            NavigationLink { MemoryMatchView() } label: {
                gameRow("Memory Match", subtitle: "Flip & match 8 pairs", icon: "rectangle.grid.2x2.fill", color: .purple)
            }
            NavigationLink { ReactionSpeedView() } label: {
                gameRow("Reaction & Tap Test", subtitle: lifestyle.bestReactionMs > 0 ? "Best: \(lifestyle.bestReactionMs) ms" : "Test reflexes & CPS", icon: "bolt.fill", color: .yellow)
            }
            NavigationLink { WordScrambleView() } label: {
                gameRow("Word Scramble", subtitle: "Unscramble tech & nature words", icon: "character.cursor.ibeam", color: .teal)
            }
        }
        .listStyle(.insetGrouped)
    }

    private func gameRow(_ title: String, subtitle: String, icon: String, color: Color) -> some View {
        HStack(spacing: 12) {
            IconBadge(systemName: icon, color: color, size: 38)
            VStack(alignment: .leading) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - 2048
private struct Game2048View: View {
    @EnvironmentObject private var lifestyle: LifestyleStore
    @State private var game = Game2048Engine()

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                MetricTile(title: "Score", value: "\(game.score)", color: .orange)
                MetricTile(title: "Best", value: "\(lifestyle.bestScore2048)", color: .accentColor)
            }
            VStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { r in
                    HStack(spacing: 6) {
                        ForEach(0..<4, id: \.self) { c in
                            tileView(value: game.board[r][c])
                        }
                    }
                }
            }
            .padding(8)
            .background(Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 14))
            .gesture(DragGesture(minimumDistance: 24).onEnded { g in
                let dx = g.translation.width, dy = g.translation.height
                if abs(dx) > abs(dy) { makeMove(dx > 0 ? .right : .left) }
                else { makeMove(dy > 0 ? .down : .up) }
            })
            HStack(spacing: 12) {
                Button("←") { makeMove(.left) }
                Button("↑") { makeMove(.up) }
                Button("↓") { makeMove(.down) }
                Button("→") { makeMove(.right) }
            }.buttonStyle(.bordered).font(.title3)
            if !game.canMove { Text("Game Over!").font(.headline).foregroundStyle(.red) }
            Button("New Game") { game = Game2048Engine() }.buttonStyle(.borderedProminent)
            Spacer()
        }
        .padding().navigationTitle("2048")
    }

    private func makeMove(_ dir: SwipeDirection) {
        if game.move(dir) {
            Haptics.tap(.light)
            if game.score > lifestyle.bestScore2048 { lifestyle.bestScore2048 = game.score }
        }
    }

    private func tileView(value val: Int) -> some View {
        let fg: Color = val <= 4 ? .primary : .white
        return RoundedRectangle(cornerRadius: 10)
            .fill(tileColor(val))
            .frame(height: 70)
            .overlay(
                Text(val == 0 ? "" : "\(val)")
                    .font(.title2.bold())
                    .foregroundStyle(fg)
            )
    }

    private func tileColor(_ v: Int) -> Color {
        switch v {
        case 0: return Color(uiColor: .secondarySystemBackground)
        case 2: return .gray.opacity(0.25)
        case 4: return .yellow.opacity(0.45)
        case 8: return .orange.opacity(0.75)
        case 16: return .orange
        case 32: return .red.opacity(0.8)
        case 64: return .red
        default: return .purple
        }
    }
}

// MARK: - Snake
private struct SnakeGameView: View {
    @EnvironmentObject private var lifestyle: LifestyleStore
    @State private var game = SnakeEngine(gridSize: 12)
    @State private var running = false
    @State private var timer: Timer?

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                MetricTile(title: "Score", value: "\(game.score)", color: .green)
                MetricTile(title: "Best", value: "\(lifestyle.bestSnakeScore)", color: .accentColor)
            }
            VStack(spacing: 2) {
                ForEach(0..<game.gridSize, id: \.self) { y in
                    HStack(spacing: 2) {
                        ForEach(0..<game.gridSize, id: \.self) { x in
                            snakeCellView(x: x, y: y)
                        }
                    }
                }
            }
            .padding(8)
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

            VStack(spacing: 6) {
                Button("↑") { game.changeDirection(.up) }.buttonStyle(.bordered)
                HStack(spacing: 24) {
                    Button("←") { game.changeDirection(.left) }.buttonStyle(.bordered)
                    Button("→") { game.changeDirection(.right) }.buttonStyle(.bordered)
                }
                Button("↓") { game.changeDirection(.down) }.buttonStyle(.bordered)
            }.font(.title3)

            if game.isGameOver { Text("Game Over!").foregroundStyle(.red).bold() }
            HStack {
                Button(running ? "Pause" : "Start") { running ? stop() : start() }.buttonStyle(.borderedProminent).tint(.green)
                Button("Reset") { stop(); game = SnakeEngine(gridSize: 12) }.buttonStyle(.bordered)
            }
            Spacer()
        }
        .padding().navigationTitle("Snake")
        .onDisappear { stop() }
    }

    private func snakeCellView(x: Int, y: Int) -> some View {
        let pt = SnakePoint(x: x, y: y)
        let color: Color
        if game.body.first == pt {
            color = .green
        } else if game.body.contains(pt) {
            color = .green.opacity(0.6)
        } else if game.food == pt {
            color = .red
        } else {
            color = Color(uiColor: .tertiarySystemFill)
        }
        return RoundedRectangle(cornerRadius: 4)
            .fill(color)
            .aspectRatio(1, contentMode: .fit)
    }

    private func start() {
        if game.isGameOver { game = SnakeEngine(gridSize: 12) }
        running = true
        timer = Timer.scheduledTimer(withTimeInterval: 0.22, repeats: true) { _ in
            game.step()
            if game.score > lifestyle.bestSnakeScore { lifestyle.bestSnakeScore = game.score }
            if game.isGameOver { stop(); Haptics.error() }
        }
    }

    private func stop() { running = false; timer?.invalidate(); timer = nil }
}

// MARK: - Tic-Tac-Toe
private struct TicTacToeView: View {
    @State private var game = TicTacToeEngine()

    var body: some View {
        VStack(spacing: 18) {
            Text(statusText).font(.title2.bold())
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(0..<9, id: \.self) { idx in
                    Button {
                        guard game.winner == nil, game.board[idx] == nil else { return }
                        _ = game.play(at: idx)
                        Haptics.tap(.light)
                        if game.winner == nil && !game.isDraw, let aiMove = game.bestMove(for: .o) {
                            _ = game.play(at: aiMove)
                        }
                    } label: {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(uiColor: .secondarySystemBackground))
                            .frame(height: 92)
                            .overlay(
                                Text(game.board[idx]?.rawValue ?? "")
                                    .font(.system(size: 46, weight: .bold))
                                    .foregroundStyle(game.board[idx] == .x ? Color.blue : Color.red)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            Button("New Game") { game = TicTacToeEngine() }.buttonStyle(.borderedProminent)
            Spacer()
        }
        .padding().navigationTitle("Tic-Tac-Toe AI")
    }

    private var statusText: String {
        if let w = game.winner { return w == .x ? "You win!" : "AI wins!" }
        if game.isDraw { return "Draw!" }
        return "Your turn (X)"
    }
}

// MARK: - Minesweeper
private struct MinesweeperView: View {
    @State private var game = MinesweeperEngine(rows: 8, cols: 8, mines: 10)
    @State private var flagMode = false

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text(game.isWon ? "You Cleared It!" : (game.isGameOver ? "Boom!" : "Mines: \(game.mineCount)"))
                    .font(.headline)
                    .foregroundStyle(game.isWon ? Color.green : (game.isGameOver ? Color.red : Color.primary))
                Spacer()
                Toggle("Flag Mode", isOn: $flagMode).labelsHidden()
                Text(flagMode ? "Flag" : "Dig").font(.caption.bold())
            }
            VStack(spacing: 3) {
                ForEach(0..<game.rows, id: \.self) { r in
                    HStack(spacing: 3) {
                        ForEach(0..<game.cols, id: \.self) { c in
                            mineCellView(row: r, col: c)
                        }
                    }
                }
            }
            Button("New Board") { game = MinesweeperEngine(rows: 8, cols: 8, mines: 10) }.buttonStyle(.borderedProminent)
            Spacer()
        }
        .padding().navigationTitle("Minesweeper")
    }

    private func mineCellView(row r: Int, col c: Int) -> some View {
        let cell = game.grid[r][c]
        let bg: Color
        if cell.isRevealed {
            bg = cell.isMine ? Color.red : Color(uiColor: .tertiarySystemBackground)
        } else {
            bg = Color.accentColor.opacity(0.28)
        }
        return Button {
            if flagMode { game.toggleFlag(row: r, col: c) } else { game.reveal(row: r, col: c) }
            Haptics.tap(.light)
        } label: {
            RoundedRectangle(cornerRadius: 5)
                .fill(bg)
                .aspectRatio(1, contentMode: .fit)
                .overlay(Text(symbol(cell)).font(.caption.bold()))
        }
        .buttonStyle(.plain)
    }

    private func symbol(_ c: MineCell) -> String {
        if c.isFlagged && !c.isRevealed { return "🚩" }
        if !c.isRevealed { return "" }
        if c.isMine { return "💣" }
        return c.adjacent > 0 ? "\(c.adjacent)" : ""
    }
}

// MARK: - Memory Match
private struct MemoryMatchView: View {
    struct Card: Identifiable { let id = UUID(); let emoji: String; var flipped = false; var matched = false }
    @State private var cards: [Card] = Self.newDeck()
    @State private var firstIdx: Int?
    @State private var moves = 0

    static func newDeck() -> [Card] {
        let icons = ["🚀", "🎯", "🔥", "💎", "🎧", "🌟", "🍀", "⚡️"]
        return (icons + icons).shuffled().map { Card(emoji: $0) }
    }

    var body: some View {
        VStack(spacing: 16) {
            let matchedCount = cards.filter(\.matched).count / 2
            HStack {
                MetricTile(title: "Moves", value: "\(moves)", color: .purple)
                MetricTile(title: "Pairs", value: "\(matchedCount)/8", color: .green)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(cards.indices, id: \.self) { idx in
                    let c = cards[idx]
                    Button { tapCard(idx) } label: {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(c.matched ? Color.green.opacity(0.25) : (c.flipped ? Color(uiColor: .secondarySystemBackground) : Color.purple.opacity(0.6)))
                            .frame(height: 76)
                            .overlay(Text(c.flipped || c.matched ? c.emoji : "?").font(.title))
                    }.buttonStyle(.plain)
                }
            }
            Button("Shuffle New Game") { cards = Self.newDeck(); firstIdx = nil; moves = 0 }.buttonStyle(.borderedProminent)
            Spacer()
        }
        .padding().navigationTitle("Memory Match")
    }

    private func tapCard(_ idx: Int) {
        guard !cards[idx].flipped, !cards[idx].matched else { return }
        cards[idx].flipped = true
        if let first = firstIdx {
            moves += 1
            if cards[first].emoji == cards[idx].emoji {
                cards[first].matched = true
                cards[idx].matched = true
                Haptics.success()
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                    cards[first].flipped = false
                    cards[idx].flipped = false
                }
            }
            firstIdx = nil
        } else {
            firstIdx = idx
        }
    }
}

// MARK: - Reaction & Tap Speed
private struct ReactionSpeedView: View {
    @EnvironmentObject private var lifestyle: LifestyleStore
    enum Phase { case idle, waiting, go, result }
    @State private var phase: Phase = .idle
    @State private var goDate = Date()
    @State private var lastMs = 0
    @State private var tapCount = 0
    @State private var tapRunning = false
    @State private var tapLeft = 5.0
    @State private var tapTimer: Timer?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Button { handleTap() } label: {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(phaseColor)
                        .frame(height: 200)
                        .overlay(
                            VStack(spacing: 6) {
                                Text(phaseText).font(.title2.bold()).foregroundStyle(.white)
                                if phase == .result {
                                    Text("\(lastMs) ms").font(.largeTitle.bold()).foregroundStyle(.white)
                                }
                            }
                        )
                }.buttonStyle(.plain)

                if lifestyle.bestReactionMs > 0 {
                    Text("Best Reaction: \(lifestyle.bestReactionMs) ms").font(.subheadline.bold())
                }

                VStack(spacing: 10) {
                    Text("5-Second Tap Speed Test").font(.headline)
                    Text("\(tapCount) taps • \(String(format: "%.1fs", tapLeft)) left").font(.subheadline.monospacedDigit())
                    Button(tapRunning ? "TAP!" : "Start 5s Test") {
                        if tapRunning {
                            tapCount += 1; Haptics.tap(.light)
                        } else {
                            tapCount = 1; tapLeft = 5.0; tapRunning = true
                            tapTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
                                if tapLeft > 0.1 { tapLeft -= 0.1 } else {
                                    tapLeft = 0; tapRunning = false; tapTimer?.invalidate()
                                }
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
                    if !tapRunning && tapCount > 0 {
                        Text(String(format: "%.1f taps / sec", Double(tapCount) / 5.0)).font(.headline).foregroundStyle(.green)
                    }
                }.omniCard()
            }.padding()
        }
        .navigationTitle("Reaction & Tap")
        .onDisappear { tapTimer?.invalidate() }
    }

    private var phaseColor: Color {
        switch phase {
        case .idle: return .blue
        case .waiting: return .red
        case .go: return .green
        case .result: return .indigo
        }
    }

    private var phaseText: String {
        switch phase {
        case .idle: return "Tap to Start Reaction Test"
        case .waiting: return "Wait for Green…"
        case .go: return "TAP NOW!"
        case .result: return "Tap to Try Again"
        }
    }

    private func handleTap() {
        switch phase {
        case .idle, .result:
            phase = .waiting
            let delay = Double.random(in: 1.5...4.0)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                if phase == .waiting { phase = .go; goDate = Date() }
            }
        case .waiting:
            phase = .idle
        case .go:
            let ms = max(1, Int(Date().timeIntervalSince(goDate) * 1000))
            lastMs = ms
            if lifestyle.bestReactionMs == 0 || ms < lifestyle.bestReactionMs {
                lifestyle.bestReactionMs = ms
            }
            phase = .result
            Haptics.success()
        }
    }
}

// MARK: - Word Scramble
private struct WordScrambleView: View {
    @State private var target = WordScrambleEngine.words.randomElement() ?? "SWIFT"
    @State private var scrambled = ""
    @State private var guess = ""
    @State private var score = 0
    @State private var feedback = ""

    var body: some View {
        VStack(spacing: 18) {
            MetricTile(title: "Score", value: "\(score)", color: .teal)
            Text(scrambled)
                .font(.system(size: 36, weight: .bold, design: .monospaced))
                .tracking(6)
                .padding(.vertical, 16)
            TextField("Type your guess…", text: $guess)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
            HStack {
                Button("Check") {
                    if WordScrambleEngine.isMatch(guess: guess, target: target) {
                        score += 1; feedback = "Correct! It was \(target)."
                        Haptics.success(); nextWord()
                    } else {
                        feedback = "Try again!"
                        Haptics.error()
                    }
                }.buttonStyle(.borderedProminent).tint(.teal)
                Button("Skip") { feedback = "Skipped: \(target)"; nextWord() }.buttonStyle(.bordered)
            }
            if !feedback.isEmpty { Text(feedback).font(.subheadline).foregroundStyle(.secondary) }
            Spacer()
        }
        .padding().navigationTitle("Word Scramble")
        .onAppear { if scrambled.isEmpty { scrambled = WordScrambleEngine.scramble(target) } }
    }

    private func nextWord() {
        target = WordScrambleEngine.words.randomElement() ?? "SWIFT"
        scrambled = WordScrambleEngine.scramble(target)
        guess = ""
    }
}
