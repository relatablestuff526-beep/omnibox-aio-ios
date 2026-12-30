import SwiftUI

struct ReferenceHubView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case elements = "Elements", morse = "Morse", nato = "NATO", roman = "Roman", sizes = "Sizes"
        var id: String { rawValue }
    }

    @State private var tab: Tab = .elements
    @State private var elemSearch = ""
    @State private var morseInput = "SOS OMNIBOX"
    @State private var natoInput = "OMNIBOX"
    @State private var romanNum = "2026"
    @State private var romanText = "MMXXVI"

    var body: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Tab.allCases) { t in
                        Button { tab = t } label: {
                            Text(t.rawValue).font(.caption.weight(.semibold))
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(tab == t ? Color.accentColor : Color(uiColor: .secondarySystemBackground), in: Capsule())
                                .foregroundStyle(tab == t ? Color.white : Color.primary)
                        }.buttonStyle(.plain)
                    }
                }.padding(.horizontal)
            }

            switch tab {
            case .elements: elementsView
            case .morse: morseView
            case .nato: natoView
            case .roman: romanView
            case .sizes: sizesView
            }
        }
        .omniBackground()
    }

    private var elementsView: some View {
        let filtered = ReferenceData.periodicTable.filter {
            elemSearch.isEmpty ||
            $0.name.localizedCaseInsensitiveContains(elemSearch) ||
            $0.symbol.localizedCaseInsensitiveContains(elemSearch) ||
            String($0.number) == elemSearch ||
            $0.category.localizedCaseInsensitiveContains(elemSearch)
        }
        return List {
            Section { TextField("Search 118 elements (name, symbol, #)…", text: $elemSearch) }
            ForEach(filtered) { el in
                HStack(spacing: 12) {
                    VStack {
                        Text("\(el.number)").font(.caption2).foregroundStyle(.secondary)
                        Text(el.symbol).font(.title3.bold())
                    }
                    .frame(width: 48, height: 48)
                    .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading) {
                        Text(el.name).font(.headline)
                        Text("\(el.category) • Mass \(el.mass)").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var morseView: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Text → Morse Code").font(.headline)
                    TextField("Enter text", text: $morseInput).textFieldStyle(.roundedBorder)
                    let enc = DevToolsEngine.encodeMorse(morseInput)
                    Text(enc).font(.title3.monospaced().bold()).textSelection(.enabled)
                    CopyButton(text: enc, label: "Copy Morse").buttonStyle(.bordered)
                }.omniCard()
                VStack(alignment: .leading, spacing: 8) {
                    Text("Decoded Check").font(.headline)
                    Text(DevToolsEngine.decodeMorse(DevToolsEngine.encodeMorse(morseInput)))
                        .font(.body.monospaced())
                }.omniCard()
            }.padding()
        }
    }

    private var natoView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Spell a word or callsign", text: $natoInput).textFieldStyle(.roundedBorder)
                let map = Dictionary(uniqueKeysWithValues: ReferenceData.natoPhonetic)
                let spelled = natoInput.uppercased().compactMap { map[String($0)] }.joined(separator: " • ")
                Text(spelled).font(.headline).foregroundStyle(Color.accentColor)
                Divider()
                ForEach(ReferenceData.natoPhonetic, id: \.0) { letter, word in
                    HStack {
                        Text(letter).font(.headline.monospaced()).frame(width: 30)
                        Text(word).font(.subheadline)
                        Spacer()
                    }
                }
            }.omniCard().padding()
        }
    }

    private var romanView: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Number → Roman (1–3999)").font(.headline)
                    TextField("e.g. 2026", text: $romanNum).keyboardType(.numberPad).textFieldStyle(.roundedBorder)
                    Text(DevToolsEngine.toRoman(Int(romanNum) ?? 0)).font(.title2.bold()).foregroundStyle(Color.accentColor)
                }.omniCard()
                VStack(alignment: .leading, spacing: 8) {
                    Text("Roman → Number").font(.headline)
                    TextField("e.g. MMXXVI", text: $romanText).textFieldStyle(.roundedBorder).textInputAutocapitalization(.characters)
                    Text(DevToolsEngine.fromRoman(romanText).map(String.init) ?? "Invalid Roman numeral").font(.title2.bold()).foregroundStyle(.green)
                }.omniCard()
            }.padding()
        }
    }

    private var sizesView: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Shoe Size Conversion").font(.headline)
                    HStack { Text("US M"); Spacer(); Text("US W"); Spacer(); Text("UK"); Spacer(); Text("EU"); Spacer(); Text("cm") }.font(.caption.bold()).foregroundStyle(.secondary)
                    ForEach(ReferenceData.shoeSizes, id: \.cm) { s in
                        HStack { Text(s.usMen); Spacer(); Text(s.usWomen); Spacer(); Text(s.uk); Spacer(); Text(s.eu); Spacer(); Text(s.cm) }
                            .font(.caption.monospacedDigit())
                        Divider()
                    }
                }.omniCard()

                VStack(alignment: .leading, spacing: 6) {
                    Text("Clothing Size Chart").font(.headline)
                    HStack { Text("Intl"); Spacer(); Text("US M"); Spacer(); Text("US W"); Spacer(); Text("EU") }.font(.caption.bold()).foregroundStyle(.secondary)
                    ForEach(ReferenceData.clothingSizes, id: \.intl) { c in
                        HStack { Text(c.intl).bold(); Spacer(); Text(c.usMen); Spacer(); Text(c.usWomen); Spacer(); Text(c.eu) }
                            .font(.caption)
                        Divider()
                    }
                }.omniCard()
            }.padding()
        }
    }
}
