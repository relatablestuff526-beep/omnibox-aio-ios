import SwiftUI

enum ToolHub: String, CaseIterable, Identifiable {
    case productivity = "Productivity"
    case calculators = "Calculators"
    case finance = "Finance"
    case security = "Security"
    case media = "Media & Files"
    case sensorsDev = "Sensors & Dev"
    case healthFun = "Health & Fun"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .productivity: return "Notes, tasks, habits, focus & journal"
        case .calculators: return "Scientific, programmer, graphing & units"
        case .finance: return "Expenses, budgets, loans & savings"
        case .security: return "Passwords, AES vault, 2FA & hashes"
        case .media: return "QR, OCR, PDF, images, sketch & color"
        case .sensorsDev: return "Clocks, GPS, level, audio, weather & dev"
        case .healthFun: return "Water, fitness, reference & 7 games"
        }
    }

    var systemName: String {
        switch self {
        case .productivity: return "checklist"
        case .calculators: return "function"
        case .finance: return "dollarsign.circle.fill"
        case .security: return "lock.shield.fill"
        case .media: return "camera.aperture"
        case .sensorsDev: return "wrench.and.screwdriver.fill"
        case .healthFun: return "heart.circle.fill"
        }
    }

    var colors: [Color] {
        switch self {
        case .productivity: return [Color(red: 0.27, green: 0.49, blue: 0.99), Color(red: 0.16, green: 0.72, blue: 0.98)]
        case .calculators: return [Color(red: 0.96, green: 0.56, blue: 0.16), Color(red: 0.98, green: 0.36, blue: 0.34)]
        case .finance: return [Color(red: 0.08, green: 0.72, blue: 0.52), Color(red: 0.24, green: 0.84, blue: 0.46)]
        case .security: return [Color(red: 0.52, green: 0.32, blue: 0.98), Color(red: 0.82, green: 0.28, blue: 0.78)]
        case .media: return [Color(red: 0.92, green: 0.26, blue: 0.56), Color(red: 0.98, green: 0.52, blue: 0.32)]
        case .sensorsDev: return [Color(red: 0.14, green: 0.62, blue: 0.88), Color(red: 0.32, green: 0.40, blue: 0.92)]
        case .healthFun: return [Color(red: 0.95, green: 0.32, blue: 0.38), Color(red: 0.98, green: 0.56, blue: 0.24)]
        }
    }
}

enum ToolID: String, CaseIterable, Identifiable, Codable {
    // Productivity
    case notes, tasks, habits, pomodoro, journal, countdowns, voiceMemos, snippets
    // Calculators
    case sciCalc, progCalc, graphingSolver, tipSplitter, unitConverter, currencyConverter, dateTimeCalc, percentRatio
    // Finance
    case expenses, subscriptions, loanCalc, compoundInterest, shoppingComparator
    // Security
    case passwordGen, encryptedVault, totpAuth, hashStudio, linkSanitizer
    // Media & Files
    case qrStudio, ocrScanner, pdfToolkit, imageUtils, sketchpad, textToSpeech, colorStudio
    // Sensors, Clocks, Weather & Dev
    case clocksSuite, flashlight, compassGPS, bubbleLevel, rulerProtractor, soundMeter, audioLab, ambientNoise, weather, deviceInspector, devTools
    // Health, Reference & Games
    case waterTracker, healthCalcs, intervalTimer, referenceHub, randomizers, miniGames

    var id: String { rawValue }

    var hub: ToolHub {
        switch self {
        case .notes, .tasks, .habits, .pomodoro, .journal, .countdowns, .voiceMemos, .snippets:
            return .productivity
        case .sciCalc, .progCalc, .graphingSolver, .tipSplitter, .unitConverter, .currencyConverter, .dateTimeCalc, .percentRatio:
            return .calculators
        case .expenses, .subscriptions, .loanCalc, .compoundInterest, .shoppingComparator:
            return .finance
        case .passwordGen, .encryptedVault, .totpAuth, .hashStudio, .linkSanitizer:
            return .security
        case .qrStudio, .ocrScanner, .pdfToolkit, .imageUtils, .sketchpad, .textToSpeech, .colorStudio:
            return .media
        case .clocksSuite, .flashlight, .compassGPS, .bubbleLevel, .rulerProtractor, .soundMeter, .audioLab, .ambientNoise, .weather, .deviceInspector, .devTools:
            return .sensorsDev
        case .waterTracker, .healthCalcs, .intervalTimer, .referenceHub, .randomizers, .miniGames:
            return .healthFun
        }
    }

    var title: String {
        switch self {
        case .notes: return "Notes"
        case .tasks: return "Tasks"
        case .habits: return "Habits"
        case .pomodoro: return "Pomodoro"
        case .journal: return "Journal"
        case .countdowns: return "Countdowns"
        case .voiceMemos: return "Voice Memos"
        case .snippets: return "Snippets"
        case .sciCalc: return "Calculator"
        case .progCalc: return "Programmer"
        case .graphingSolver: return "Graph & Solve"
        case .tipSplitter: return "Tip Splitter"
        case .unitConverter: return "Unit Converter"
        case .currencyConverter: return "Currency"
        case .dateTimeCalc: return "Date & Epoch"
        case .percentRatio: return "Percent & Ratio"
        case .expenses: return "Expenses"
        case .subscriptions: return "Subscriptions"
        case .loanCalc: return "Loan & Mortgage"
        case .compoundInterest: return "Compound Growth"
        case .shoppingComparator: return "Shopping & Deals"
        case .passwordGen: return "Password Gen"
        case .encryptedVault: return "AES Vault"
        case .totpAuth: return "2FA Authenticator"
        case .hashStudio: return "Hash & JWT"
        case .linkSanitizer: return "Link Sanitizer"
        case .qrStudio: return "QR Studio"
        case .ocrScanner: return "OCR Scanner"
        case .pdfToolkit: return "PDF Toolkit"
        case .imageUtils: return "Image Tools"
        case .sketchpad: return "Sketch & Sign"
        case .textToSpeech: return "Text to Speech"
        case .colorStudio: return "Color Studio"
        case .clocksSuite: return "Clocks Suite"
        case .flashlight: return "Flashlight"
        case .compassGPS: return "Compass & GPS"
        case .bubbleLevel: return "Bubble Level"
        case .rulerProtractor: return "Ruler & Angle"
        case .soundMeter: return "dB Sound Meter"
        case .audioLab: return "Tone & Tuner"
        case .ambientNoise: return "Ambient Noise"
        case .weather: return "Weather"
        case .deviceInspector: return "Device Info"
        case .devTools: return "Dev Utilities"
        case .waterTracker: return "Water Tracker"
        case .healthCalcs: return "Health & Sleep"
        case .intervalTimer: return "HIIT Timer"
        case .referenceHub: return "Reference Hub"
        case .randomizers: return "Randomizers"
        case .miniGames: return "Mini-Games"
        }
    }

    var subtitle: String {
        switch self {
        case .notes: return "Markdown, folders, tags & pin"
        case .tasks: return "Priorities, subtasks & recurring"
        case .habits: return "Streaks, heat-map & charts"
        case .pomodoro: return "Focus cycles & session stats"
        case .journal: return "Mood log & daily gratitude"
        case .countdowns: return "Events, birthdays & milestones"
        case .voiceMemos: return "Record, play & transcribe"
        case .snippets: return "Clipboard history & templates"
        case .sciCalc: return "Scientific, history & DEG/RAD"
        case .progCalc: return "HEX/DEC/OCT/BIN & bitwise"
        case .graphingSolver: return "Equations & y=f(x) plots"
        case .tipSplitter: return "Tax, tip % & bill shares"
        case .unitConverter: return "13 measurement categories"
        case .currencyConverter: return "Live API + offline fallback"
        case .dateTimeCalc: return "Age, business days & epoch"
        case .percentRatio: return "Discounts, markup & aspect"
        case .expenses: return "Income, budgets, charts & CSV"
        case .subscriptions: return "Renewals & annual spend"
        case .loanCalc: return "Amortization & extra payments"
        case .compoundInterest: return "Savings & inflation curve"
        case .shoppingComparator: return "Checklist & unit-price check"
        case .passwordGen: return "Passwords, passphrases & entropy"
        case .encryptedVault: return "AES-GCM protected secrets"
        case .totpAuth: return "RFC 6238 live 2FA codes"
        case .hashStudio: return "SHA/MD5/HMAC/Base64/Hex/JWT"
        case .linkSanitizer: return "Strip tracking URL parameters"
        case .qrStudio: return "Scan & generate custom QR codes"
        case .ocrScanner: return "On-device Vision text extract"
        case .pdfToolkit: return "Image to PDF, view & merge"
        case .imageUtils: return "Resize, compress, EXIF & filter"
        case .sketchpad: return "PencilKit drawing & signature"
        case .textToSpeech: return "Natural voice speech reader"
        case .colorStudio: return "HEX/RGB/HSL/CMYK & WCAG"
        case .clocksSuite: return "World clock, alarms, stopwatch"
        case .flashlight: return "Torch, SOS & screen softbox"
        case .compassGPS: return "Heading, coords, speed & map"
        case .bubbleLevel: return "2-axis level & clinometer"
        case .rulerProtractor: return "On-screen cm/inch & angle"
        case .soundMeter: return "Live mic decibel graph"
        case .audioLab: return "Tone gen, tuner & metronome"
        case .ambientNoise: return "White, pink, brown & rain"
        case .weather: return "Open-Meteo forecast & UV"
        case .deviceInspector: return "Battery, storage & sensors"
        case .devTools: return "JSON, Regex, Diff, Cron, IP"
        case .waterTracker: return "Daily goal ring & streak log"
        case .healthCalcs: return "BMI, TDEE, 1RM, pace & breath"
        case .intervalTimer: return "Tabata & custom HIIT rounds"
        case .referenceHub: return "Periodic table, Morse, NATO"
        case .randomizers: return "Coin, dice, wheel & teams"
        case .miniGames: return "2048, Snake, Mines & 4 more"
        }
    }

    var systemName: String {
        switch self {
        case .notes: return "note.text"
        case .tasks: return "checkmark.circle"
        case .habits: return "flame.fill"
        case .pomodoro: return "timer"
        case .journal: return "book.closed.fill"
        case .countdowns: return "calendar.badge.clock"
        case .voiceMemos: return "waveform"
        case .snippets: return "doc.on.clipboard"
        case .sciCalc: return "plus.forwardslash.minus"
        case .progCalc: return "number.square.fill"
        case .graphingSolver: return "chart.xyaxis.line"
        case .tipSplitter: return "percent"
        case .unitConverter: return "arrow.left.arrow.right"
        case .currencyConverter: return "banknote.fill"
        case .dateTimeCalc: return "calendar"
        case .percentRatio: return "aspectratio"
        case .expenses: return "chart.pie.fill"
        case .subscriptions: return "repeat.circle.fill"
        case .loanCalc: return "house.fill"
        case .compoundInterest: return "chart.line.uptrend.xyaxis"
        case .shoppingComparator: return "cart.fill"
        case .passwordGen: return "key.fill"
        case .encryptedVault: return "lock.fill"
        case .totpAuth: return "shield.checkered"
        case .hashStudio: return "number"
        case .linkSanitizer: return "link.badge.plus"
        case .qrStudio: return "qrcode.viewfinder"
        case .ocrScanner: return "text.viewfinder"
        case .pdfToolkit: return "doc.richtext.fill"
        case .imageUtils: return "photo.stack.fill"
        case .sketchpad: return "pencil.tip.crop.circle"
        case .textToSpeech: return "speaker.wave.3.fill"
        case .colorStudio: return "paintpalette.fill"
        case .clocksSuite: return "clock.fill"
        case .flashlight: return "flashlight.on.fill"
        case .compassGPS: return "location.north.circle.fill"
        case .bubbleLevel: return "level.fill"
        case .rulerProtractor: return "ruler.fill"
        case .soundMeter: return "mic.badge.plus"
        case .audioLab: return "tuningfork"
        case .ambientNoise: return "cloud.rain.fill"
        case .weather: return "sun.max.fill"
        case .deviceInspector: return "cpu.fill"
        case .devTools: return "chevron.left.forwardslash.chevron.right"
        case .waterTracker: return "drop.fill"
        case .healthCalcs: return "heart.text.square.fill"
        case .intervalTimer: return "figure.run"
        case .referenceHub: return "books.vertical.fill"
        case .randomizers: return "dice.fill"
        case .miniGames: return "gamecontroller.fill"
        }
    }

    var keywords: String {
        "\(title) \(subtitle) \(hub.rawValue) \(rawValue)".lowercased()
    }

    static func tools(in hub: ToolHub) -> [ToolID] {
        allCases.filter { $0.hub == hub }
    }
}

struct ToolRouterView: View {
    @EnvironmentObject private var settings: AppSettings
    let tool: ToolID

    var body: some View {
        destinationView
            .navigationTitle(tool.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.select()
                        settings.togglePin(tool)
                    } label: {
                        Image(systemName: settings.isPinned(tool) ? "pin.fill" : "pin")
                    }
                    .accessibilityLabel(settings.isPinned(tool) ? "Unpin tool" : "Pin tool")
                }
            }
            .onAppear {
                settings.recordRecent(tool)
            }
    }

    @ViewBuilder
    private var destinationView: some View {
        switch tool {
        case .notes: NotesView()
        case .tasks: TasksView()
        case .habits: HabitsView()
        case .pomodoro: PomodoroView()
        case .journal: JournalView()
        case .countdowns: CountdownsView()
        case .voiceMemos: VoiceMemosView()
        case .snippets: ClipboardSnippetsView()
        case .sciCalc: ScientificCalculatorView()
        case .progCalc: ProgrammerCalculatorView()
        case .graphingSolver: GraphingSolverView()
        case .tipSplitter: TipSplitterView()
        case .unitConverter: UnitConverterView()
        case .currencyConverter: CurrencyConverterView()
        case .dateTimeCalc: DateTimeCalcView()
        case .percentRatio: PercentRatioView()
        case .expenses: ExpenseTrackerView()
        case .subscriptions: SubscriptionsView()
        case .loanCalc: LoanMortgageView()
        case .compoundInterest: CompoundInterestView()
        case .shoppingComparator: ShoppingComparatorView()
        case .passwordGen: PasswordGeneratorView()
        case .encryptedVault: EncryptedVaultView()
        case .totpAuth: TOTPAuthenticatorView()
        case .hashStudio: HashEncodingView()
        case .linkSanitizer: LinkSanitizerView()
        case .qrStudio: QRBarcodeStudioView()
        case .ocrScanner: OCRScannerView()
        case .pdfToolkit: PDFToolkitView()
        case .imageUtils: ImageUtilitiesView()
        case .sketchpad: SketchpadView()
        case .textToSpeech: TextToSpeechView()
        case .colorStudio: ColorStudioView()
        case .clocksSuite: ClocksSuiteView()
        case .flashlight: FlashlightView()
        case .compassGPS: CompassGPSView()
        case .bubbleLevel: LevelClinometerView()
        case .rulerProtractor: RulerProtractorView()
        case .soundMeter: SoundMeterView()
        case .audioLab: AudioLabView()
        case .ambientNoise: AmbientNoiseView()
        case .weather: WeatherView()
        case .deviceInspector: DeviceInspectorView()
        case .devTools: DevToolsView()
        case .waterTracker: WaterTrackerView()
        case .healthCalcs: HealthCalculatorsView()
        case .intervalTimer: IntervalTimerView()
        case .referenceHub: ReferenceHubView()
        case .randomizers: RandomizersView()
        case .miniGames: MiniGamesView()
        }
    }
}
