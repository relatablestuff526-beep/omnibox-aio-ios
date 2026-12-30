import XCTest
@testable import OmniBox

final class GameEnginesAndStoresTests: XCTestCase {
    func test2048SlideAndMerge() {
        let res = Game2048Engine.slideAndMergeRow([2, 2, 4, 0])
        XCTAssertEqual(res.row, [4, 4, 0, 0])
        XCTAssertEqual(res.gained, 4)

        var game = Game2048Engine(board: [
            [2, 2, 0, 0],
            [4, 0, 4, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ])
        XCTAssertTrue(game.move(.left, spawn: false))
        XCTAssertEqual(game.score, 12)
        XCTAssertEqual(game.board[0], [4, 0, 0, 0])
        XCTAssertEqual(game.board[1], [8, 0, 0, 0])
        XCTAssertTrue(game.canMove)
    }

    func testSnakeAndTicTacToeAndMinesweeper() {
        var snake = SnakeEngine(gridSize: 10)
        let oldHead = snake.body[0]
        snake.changeDirection(.left) // illegal 180 reversal ignored
        XCTAssertEqual(snake.direction, .right)
        snake.food = SnakePoint(x: oldHead.x + 1, y: oldHead.y)
        snake.step(spawnFood: false)
        XCTAssertEqual(snake.score, 10)
        XCTAssertEqual(snake.body.count, 4)

        var ttt = TicTacToeEngine()
        _ = ttt.play(at: 0) // X
        _ = ttt.play(at: 4) // O
        _ = ttt.play(at: 1) // X
        // AI O must block X at index 2!
        XCTAssertEqual(ttt.bestMove(for: .o), 2)

        var ms = MinesweeperEngine(rows: 5, cols: 5, mines: 1)
        ms.grid = Array(repeating: Array(repeating: MineCell(), count: 5), count: 5)
        ms.grid[0][0].isMine = true
        ms.recomputeAdjacency()
        ms.toggleFlag(row: 0, col: 0)
        XCTAssertTrue(ms.grid[0][0].isFlagged)
        ms.reveal(row: 4, col: 4) // Flood-fills entire safe region
        XCTAssertTrue(ms.isWon)

        XCTAssertTrue(WordScrambleEngine.isMatch(guess: "  swift ", target: "SWIFT"))
        XCTAssertEqual(WordScrambleEngine.scramble("PLANET").count, 6)
    }

    func testAudioPitchNoteDetection() {
        let freq440 = AudioSynthEngine.noteName(for: 440.0)
        XCTAssertEqual(freq440.note, "A4")
        XCTAssertEqual(freq440.centsOff, 0, accuracy: 0.1)

        // Synthesize clean 440 Hz sine buffer and verify pitch detector finds ~440 Hz
        let sr = 44100.0
        let buf = (0..<2048).map { Float(sin(2.0 * .pi * 440.0 * Double($0) / sr)) }
        let detected = AudioSynthEngine.detectFrequency(samples: buf, sampleRate: sr)
        XCTAssertNotNil(detected)
        XCTAssertEqual(detected ?? 0, 440.0, accuracy: 8.0)
    }

    @MainActor
    func testStoresPersistenceVaultAndFullBackupRoundTrip() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("omnibox-test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let key = CryptoEngine.generateSymmetricKeyData()
        let prod = ProductivityStore(directory: tempDir, seedDefaults: false)
        prod.addNote(title: "Test Note", body: "Body")
        prod.tasks.append(TaskItem(title: "Daily Task", dueDate: Date(), recurrence: .daily))
        prod.toggleTaskCompletion(prod.tasks[0].id)
        // Completing a recurring task spawns the next occurrence
        XCTAssertEqual(prod.tasks.count, 2)

        let habit = HabitItem(name: "Run")
        prod.habits.append(habit)
        prod.toggleHabitToday(habit.id)
        XCTAssertEqual(prod.habits[0].currentStreak(), 1)

        let fin = FinanceStore(directory: tempDir, seedDefaults: false)
        fin.transactions.append(FinanceTransaction(title: "Coffee", amount: 5.5, kind: .expense, category: "Food"))
        fin.subscriptions.append(SubscriptionItem(name: "Music", price: 10, cycle: .monthly))
        XCTAssertEqual(fin.annualSubscriptionSpend, 120, accuracy: 1e-6)
        XCTAssertTrue(fin.transactionsCSV().contains("Coffee"))

        let sec = VaultAndSecurityStore(directory: tempDir, overrideKeyData: key)
        try sec.saveVaultItem(title: "Bank", kind: .login, payload: VaultPayload(username: "alice", secret: "s3cr3t"))
        let dec = sec.decryptVaultItem(sec.vaultItems[0])
        XCTAssertEqual(dec?.secret, "s3cr3t")

        let life = LifestyleStore(directory: tempDir, seedDefaults: false)
        life.addWater(500)
        XCTAssertEqual(life.todayWaterMl, 500)

        let settings = AppSettings()
        let backupData = try BackupManager.makeBackupData(settings: settings, productivity: prod, finance: fin, security: sec, lifestyle: life)

        let prod2 = ProductivityStore(directory: tempDir, seedDefaults: false)
        let fin2 = FinanceStore(directory: tempDir, seedDefaults: false)
        let sec2 = VaultAndSecurityStore(directory: tempDir, overrideKeyData: key)
        let life2 = LifestyleStore(directory: tempDir, seedDefaults: false)
        prod2.notes.removeAll()
        try BackupManager.restore(from: backupData, settings: settings, productivity: prod2, finance: fin2, security: sec2, lifestyle: life2)
        XCTAssertEqual(prod2.notes.first?.title, "Test Note")
        XCTAssertEqual(life2.todayWaterMl, 500)
        XCTAssertEqual(sec2.decryptVaultItem(sec2.vaultItems[0])?.username, "alice")
    }

    func testToolRegistryIntegrity() {
        XCTAssertEqual(ToolID.allCases.count, 50)
        XCTAssertEqual(Set(ToolID.allCases.map(\.rawValue)).count, ToolID.allCases.count)
        for hub in ToolHub.allCases {
            XCTAssertFalse(ToolID.tools(in: hub).isEmpty, "Hub \(hub.rawValue) has no tools")
        }
    }
}
