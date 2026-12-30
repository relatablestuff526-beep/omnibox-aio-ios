import SwiftUI

struct UnitConverterView: View {
    @State private var category: UnitCategory = .length
    @State private var fromIndex = 0
    @State private var toIndex = 4
    @State private var inputText = "100"

    private var units: [UnitItem] { category.units }
    private var safeFrom: UnitItem { units[min(fromIndex, units.count - 1)] }
    private var safeTo: UnitItem { units[min(toIndex, units.count - 1)] }
    private var outputValue: Double {
        ConvertersEngine.convert(value: Double(inputText) ?? 0, from: safeFrom, to: safeTo, category: category)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(UnitCategory.allCases) { cat in
                            Button {
                                category = cat
                                fromIndex = 0
                                toIndex = min(1, cat.units.count - 1)
                                Haptics.select()
                            } label: {
                                Label(cat.rawValue, systemImage: cat.symbol)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .background(category == cat ? Color.accentColor : Color(uiColor: .secondarySystemBackground), in: Capsule())
                                    .foregroundStyle(category == cat ? Color.white : Color.primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(spacing: 12) {
                    HStack {
                        TextField("Value", text: $inputText)
                            .keyboardType(.decimalPad)
                            .font(.title2.weight(.bold).monospacedDigit())
                            .textFieldStyle(.roundedBorder)
                        Picker("From", selection: $fromIndex) {
                            ForEach(units.indices, id: \.self) { i in
                                Text("\(units[i].name) (\(units[i].abbr))").tag(i)
                            }
                        }
                    }

                    Button {
                        let tmp = fromIndex
                        fromIndex = toIndex
                        toIndex = tmp
                        Haptics.tap(.light)
                    } label: {
                        Label("Swap Units", systemImage: "arrow.up.arrow.down")
                    }
                    .buttonStyle(.bordered)

                    HStack {
                        Text(MathEngine.format(outputValue))
                            .font(.title.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color.accentColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        Spacer()
                        Picker("To", selection: $toIndex) {
                            ForEach(units.indices, id: \.self) { i in
                                Text("\(units[i].name) (\(units[i].abbr))").tag(i)
                            }
                        }
                    }
                    CopyButton(text: "\(MathEngine.format(outputValue)) \(safeTo.abbr)", label: "Copy Result")
                        .buttonStyle(.bordered)
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("All \(category.rawValue) Equivalents").font(.headline)
                    ForEach(units) { u in
                        let v = ConvertersEngine.convert(value: Double(inputText) ?? 0, from: safeFrom, to: u, category: category)
                        HStack {
                            Text(u.name).font(.subheadline)
                            Spacer()
                            Text("\(MathEngine.format(v)) \(u.abbr)").font(.subheadline.weight(.semibold).monospacedDigit())
                        }
                        if u.id != units.last?.id { Divider() }
                    }
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }
}
