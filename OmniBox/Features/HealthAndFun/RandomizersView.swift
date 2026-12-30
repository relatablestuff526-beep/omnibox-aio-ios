import SwiftUI

struct RandomizersView: View {
    @State private var coinResult = "Tap Flip"
    @State private var diceSides = 6
    @State private var diceCount = 2
    @State private var diceResults: [Int] = []
    @State private var minNum = "1"
    @State private var maxNum = "100"
    @State private var randomNumResult = "—"
    @State private var listInput = "Pizza\nTacos\nSushi\nBurgers\nRamen"
    @State private var pickedItem = "—"
    @State private var teamsResult: [[String]] = []
    @State private var teamCount = 2

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    Text("Coin Flip").font(.headline)
                    Text(coinResult).font(.largeTitle.bold()).foregroundStyle(Color.orange)
                    Button("Flip Coin") {
                        coinResult = Bool.random() ? "Heads" : "Tails"
                        Haptics.tap(.medium)
                    }.buttonStyle(.borderedProminent).tint(.orange)
                }.omniCard()

                VStack(spacing: 10) {
                    Text("Dice Roller").font(.headline)
                    HStack {
                        Stepper("Dice: \(diceCount)", value: $diceCount, in: 1...10)
                        Picker("Sides", selection: $diceSides) {
                            ForEach([4, 6, 8, 10, 12, 20, 100], id: \.self) { Text("d\($0)").tag($0) }
                        }
                    }
                    if !diceResults.isEmpty {
                        Text(diceResults.map(String.init).joined(separator: "  •  "))
                            .font(.title2.bold().monospacedDigit())
                        Text("Sum: \(diceResults.reduce(0, +))").font(.caption).foregroundStyle(.secondary)
                    }
                    Button("Roll \(diceCount)d\(diceSides)") {
                        diceResults = (0..<diceCount).map { _ in Int.random(in: 1...diceSides) }
                        Haptics.tap(.heavy)
                    }.buttonStyle(.borderedProminent)
                }.omniCard()

                VStack(spacing: 10) {
                    Text("Random Number").font(.headline)
                    HStack {
                        TextField("Min", text: $minNum).keyboardType(.numbersAndPunctuation).textFieldStyle(.roundedBorder)
                        TextField("Max", text: $maxNum).keyboardType(.numbersAndPunctuation).textFieldStyle(.roundedBorder)
                    }
                    Text(randomNumResult).font(.title.bold().monospacedDigit()).foregroundStyle(Color.accentColor)
                    Button("Generate") {
                        let lo = Int(minNum) ?? 1
                        let hi = max(lo, Int(maxNum) ?? 100)
                        randomNumResult = String(Int.random(in: lo...hi))
                        Haptics.tap(.light)
                    }.buttonStyle(.borderedProminent)
                }.omniCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("List Picker & Team Shuffler").font(.headline)
                    TextEditor(text: $listInput).frame(minHeight: 100)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.25)))
                    Stepper("Teams: \(teamCount)", value: $teamCount, in: 2...6)
                    HStack {
                        Button("Pick One") {
                            let items = listItems()
                            pickedItem = items.randomElement() ?? "Empty list"
                            Haptics.success()
                        }.buttonStyle(.borderedProminent)
                        Button("Shuffle Teams") {
                            let shuffled = listItems().shuffled()
                            var groups = Array(repeating: [String](), count: teamCount)
                            for (i, item) in shuffled.enumerated() { groups[i % teamCount].append(item) }
                            teamsResult = groups
                            Haptics.success()
                        }.buttonStyle(.bordered)
                    }
                    Text("Picked: \(pickedItem)").font(.headline).foregroundStyle(.green)
                    ForEach(Array(teamsResult.enumerated()), id: \.offset) { idx, team in
                        Text("Team \(idx + 1): \(team.joined(separator: ", "))").font(.caption)
                    }
                }.omniCard()
            }
            .padding()
        }
        .omniBackground()
    }

    private func listItems() -> [String] {
        listInput.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
}
