import Foundation

// MARK: - 2048 Engine
enum SwipeDirection {
    case left, right, up, down
}

struct Game2048Engine {
    var board: [[Int]]
    var score: Int = 0

    init(board: [[Int]]? = nil) {
        if let board {
            self.board = board
        } else {
            self.board = Array(repeating: Array(repeating: 0, count: 4), count: 4)
            spawnRandom()
            spawnRandom()
        }
    }

    static func slideAndMergeRow(_ row: [Int]) -> (row: [Int], gained: Int) {
        let nonZero = row.filter { $0 != 0 }
        var merged: [Int] = []
        var gained = 0
        var i = 0
        while i < nonZero.count {
            if i + 1 < nonZero.count && nonZero[i] == nonZero[i + 1] {
                let val = nonZero[i] * 2
                merged.append(val)
                gained += val
                i += 2
            } else {
                merged.append(nonZero[i])
                i += 1
            }
        }
        while merged.count < 4 { merged.append(0) }
        return (merged, gained)
    }

    @discardableResult
    mutating func move(_ direction: SwipeDirection, spawn: Bool = true) -> Bool {
        let old = board
        var totalGain = 0
        switch direction {
        case .left:
            for r in 0..<4 {
                let res = Self.slideAndMergeRow(board[r])
                board[r] = res.row
                totalGain += res.gained
            }
        case .right:
            for r in 0..<4 {
                let res = Self.slideAndMergeRow(Array(board[r].reversed()))
                board[r] = Array(res.row.reversed())
                totalGain += res.gained
            }
        case .up:
            for c in 0..<4 {
                let col = (0..<4).map { board[$0][c] }
                let res = Self.slideAndMergeRow(col)
                for r in 0..<4 { board[r][c] = res.row[r] }
                totalGain += res.gained
            }
        case .down:
            for c in 0..<4 {
                let col = (0..<4).reversed().map { board[$0][c] }
                let res = Self.slideAndMergeRow(col)
                let rev = Array(res.row.reversed())
                for r in 0..<4 { board[r][c] = rev[r] }
                totalGain += res.gained
            }
        }
        if board != old {
            score += totalGain
            if spawn { spawnRandom() }
            return true
        }
        return false
    }

    mutating func spawnRandom() {
        var empties: [(Int, Int)] = []
        for r in 0..<4 {
            for c in 0..<4 where board[r][c] == 0 {
                empties.append((r, c))
            }
        }
        guard let pick = empties.randomElement() else { return }
        board[pick.0][pick.1] = Int.random(in: 0..<10) == 0 ? 4 : 2
    }

    var canMove: Bool {
        for r in 0..<4 {
            for c in 0..<4 {
                if board[r][c] == 0 { return true }
                if c + 1 < 4 && board[r][c] == board[r][c + 1] { return true }
                if r + 1 < 4 && board[r][c] == board[r + 1][c] { return true }
            }
        }
        return false
    }

    var hasWon: Bool {
        board.contains { $0.contains { $0 >= 2048 } }
    }
}

// MARK: - Tic-Tac-Toe Minimax AI
struct TicTacToeEngine {
    enum Mark: String, Equatable { case x = "X", o = "O" }

    var board: [Mark?] = Array(repeating: nil, count: 9)
    var current: Mark = .x

    static let winLines = [
        [0, 1, 2], [3, 4, 5], [6, 7, 8],
        [0, 3, 6], [1, 4, 7], [2, 5, 8],
        [0, 4, 8], [2, 4, 6]
    ]

    static func winner(on board: [Mark?]) -> Mark? {
        for line in winLines {
            if let a = board[line[0]], a == board[line[1]], a == board[line[2]] {
                return a
            }
        }
        return nil
    }

    var winner: Mark? { Self.winner(on: board) }
    var isDraw: Bool { winner == nil && !board.contains(nil) }

    mutating func play(at index: Int) -> Bool {
        guard (0..<9).contains(index), board[index] == nil, winner == nil else { return false }
        board[index] = current
        current = (current == .x) ? .o : .x
        return true
    }

    func bestMove(for player: Mark) -> Int? {
        var bestScore = Int.min
        var bestIdx: Int?
        var copy = board
        for i in 0..<9 where copy[i] == nil {
            copy[i] = player
            let score = minimax(&copy, isMax: false, ai: player, depth: 0)
            copy[i] = nil
            if score > bestScore {
                bestScore = score
                bestIdx = i
            }
        }
        return bestIdx
    }

    private func minimax(_ b: inout [Mark?], isMax: Bool, ai: Mark, depth: Int) -> Int {
        let opp: Mark = ai == .x ? .o : .x
        if let w = Self.winner(on: b) {
            return w == ai ? (10 - depth) : (depth - 10)
        }
        if !b.contains(nil) { return 0 }
        var best = isMax ? Int.min : Int.max
        for i in 0..<9 where b[i] == nil {
            b[i] = isMax ? ai : opp
            let val = minimax(&b, isMax: !isMax, ai: ai, depth: depth + 1)
            b[i] = nil
            best = isMax ? max(best, val) : min(best, val)
        }
        return best
    }
}

// MARK: - Snake Engine
struct SnakePoint: Equatable, Hashable {
    let x: Int
    let y: Int
}

struct SnakeEngine {
    let gridSize: Int
    var body: [SnakePoint]
    var direction: SwipeDirection = .right
    var food: SnakePoint
    var score: Int = 0
    var isGameOver: Bool = false

    init(gridSize: Int = 14) {
        self.gridSize = gridSize
        let mid = gridSize / 2
        self.body = [SnakePoint(x: mid, y: mid), SnakePoint(x: mid - 1, y: mid), SnakePoint(x: mid - 2, y: mid)]
        self.food = SnakePoint(x: min(gridSize - 2, mid + 3), y: mid)
    }

    mutating func changeDirection(_ newDir: SwipeDirection) {
        let opposite: [SwipeDirection: SwipeDirection] = [.left: .right, .right: .left, .up: .down, .down: .up]
        if opposite[direction] != newDir {
            direction = newDir
        }
    }

    mutating func step(spawnFood: Bool = true) {
        guard !isGameOver, let head = body.first else { return }
        let next: SnakePoint
        switch direction {
        case .up: next = SnakePoint(x: head.x, y: head.y - 1)
        case .down: next = SnakePoint(x: head.x, y: head.y + 1)
        case .left: next = SnakePoint(x: head.x - 1, y: head.y)
        case .right: next = SnakePoint(x: head.x + 1, y: head.y)
        }
        if next.x < 0 || next.y < 0 || next.x >= gridSize || next.y >= gridSize || body.contains(next) {
            isGameOver = true
            return
        }
        body.insert(next, at: 0)
        if next == food {
            score += 10
            if spawnFood { placeFood() }
        } else {
            body.removeLast()
        }
    }

    mutating func placeFood() {
        let occupied = Set(body)
        var free: [SnakePoint] = []
        for y in 0..<gridSize {
            for x in 0..<gridSize {
                let pt = SnakePoint(x: x, y: y)
                if !occupied.contains(pt) { free.append(pt) }
            }
        }
        if let pick = free.randomElement() {
            food = pick
        }
    }
}

// MARK: - Minesweeper Engine
struct MineCell: Equatable {
    var isMine: Bool = false
    var isRevealed: Bool = false
    var isFlagged: Bool = false
    var adjacent: Int = 0
}

struct MinesweeperEngine {
    let rows: Int
    let cols: Int
    let mineCount: Int
    var grid: [[MineCell]]
    var isGameOver: Bool = false
    var isWon: Bool = false

    init(rows: Int = 8, cols: Int = 8, mines: Int = 10) {
        self.rows = rows
        self.cols = cols
        self.mineCount = min(mines, rows * cols - 1)
        self.grid = Array(repeating: Array(repeating: MineCell(), count: cols), count: rows)
        placeMines()
    }

    mutating func placeMines(excluding safe: (Int, Int)? = nil) {
        var placed = 0
        while placed < mineCount {
            let r = Int.random(in: 0..<rows)
            let c = Int.random(in: 0..<cols)
            if grid[r][c].isMine { continue }
            if let safe, safe.0 == r && safe.1 == c { continue }
            grid[r][c].isMine = true
            placed += 1
        }
        recomputeAdjacency()
    }

    mutating func recomputeAdjacency() {
        for r in 0..<rows {
            for c in 0..<cols {
                if grid[r][c].isMine { continue }
                var count = 0
                for dr in -1...1 {
                    for dc in -1...1 where !(dr == 0 && dc == 0) {
                        let nr = r + dr, nc = c + dc
                        if nr >= 0, nr < rows, nc >= 0, nc < cols, grid[nr][nc].isMine {
                            count += 1
                        }
                    }
                }
                grid[r][c].adjacent = count
            }
        }
    }

    mutating func reveal(row: Int, col: Int) {
        guard !isGameOver, !isWon, row >= 0, row < rows, col >= 0, col < cols else { return }
        if grid[row][col].isRevealed || grid[row][col].isFlagged { return }
        if grid[row][col].isMine {
            grid[row][col].isRevealed = true
            isGameOver = true
            return
        }
        var queue = [(row, col)]
        while let (r, c) = queue.popLast() {
            if grid[r][c].isRevealed || grid[r][c].isFlagged { continue }
            grid[r][c].isRevealed = true
            if grid[r][c].adjacent == 0 {
                for dr in -1...1 {
                    for dc in -1...1 where !(dr == 0 && dc == 0) {
                        let nr = r + dr, nc = c + dc
                        if nr >= 0, nr < rows, nc >= 0, nc < cols, !grid[nr][nc].isRevealed {
                            queue.append((nr, nc))
                        }
                    }
                }
            }
        }
        checkWin()
    }

    mutating func toggleFlag(row: Int, col: Int) {
        guard !isGameOver, !isWon, !grid[row][col].isRevealed else { return }
        grid[row][col].isFlagged.toggle()
    }

    private mutating func checkWin() {
        for r in 0..<rows {
            for c in 0..<cols {
                if !grid[r][c].isMine && !grid[r][c].isRevealed { return }
            }
        }
        isWon = true
    }
}

// MARK: - Word Scramble
enum WordScrambleEngine {
    static let words = [
        "SWIFT", "CIPHER", "PLANET", "QUARTZ", "BRIDGE", "GALAXY", "ANCHOR",
        "BEACON", "COMPASS", "MEADOW", "ROCKET", "SILVER", "HORIZON", "CRYSTAL",
        "ORCHID", "LANTERN", "SOLAR", "VECTOR", "HARBOR", "TIMBER", "VOLCANO"
    ]

    static func scramble(_ word: String) -> String {
        let letters = Array(word)
        guard letters.count > 1 else { return word }
        var attempt = letters.shuffled()
        var tries = 0
        while attempt == letters && tries < 8 {
            attempt = letters.shuffled()
            tries += 1
        }
        return String(attempt)
    }

    static func isMatch(guess: String, target: String) -> Bool {
        guess.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == target.uppercased()
    }
}
