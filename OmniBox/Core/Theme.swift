import SwiftUI

enum AppThemeMode: String, CaseIterable, Identifiable, Codable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
    case oled = "OLED Black"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark, .oled: return .dark
        }
    }
}

enum AccentPalette: String, CaseIterable, Identifiable, Codable {
    case indigo = "Indigo"
    case cyan = "Cyan"
    case emerald = "Emerald"
    case violet = "Violet"
    case rose = "Rose"
    case amber = "Amber"
    case mint = "Mint"
    case coral = "Coral"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .indigo: return Color(red: 0.31, green: 0.42, blue: 0.97)
        case .cyan: return Color(red: 0.08, green: 0.72, blue: 0.92)
        case .emerald: return Color(red: 0.12, green: 0.75, blue: 0.50)
        case .violet: return Color(red: 0.58, green: 0.36, blue: 0.98)
        case .rose: return Color(red: 0.93, green: 0.28, blue: 0.53)
        case .amber: return Color(red: 0.96, green: 0.62, blue: 0.12)
        case .mint: return Color(red: 0.15, green: 0.80, blue: 0.72)
        case .coral: return Color(red: 0.96, green: 0.40, blue: 0.33)
        }
    }

    var secondary: Color {
        switch self {
        case .indigo: return Color(red: 0.48, green: 0.32, blue: 0.98)
        case .cyan: return Color(red: 0.20, green: 0.52, blue: 0.98)
        case .emerald: return Color(red: 0.18, green: 0.84, blue: 0.68)
        case .violet: return Color(red: 0.86, green: 0.32, blue: 0.78)
        case .rose: return Color(red: 0.98, green: 0.48, blue: 0.34)
        case .amber: return Color(red: 0.98, green: 0.40, blue: 0.22)
        case .mint: return Color(red: 0.25, green: 0.64, blue: 0.95)
        case .coral: return Color(red: 0.98, green: 0.60, blue: 0.24)
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [color, secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct OmniCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let oled: Bool
    let padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(borderColor, lineWidth: 1)
                    )
            }
    }

    private var cardFill: Color {
        if oled && scheme == .dark {
            return Color(red: 0.06, green: 0.06, blue: 0.08)
        }
        return scheme == .dark
            ? Color(uiColor: .secondarySystemGroupedBackground)
            : Color(uiColor: .systemBackground)
    }

    private var borderColor: Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06)
    }
}

struct OmniBackgroundModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let oled: Bool

    func body(content: Content) -> some View {
        content.background(bgColor.ignoresSafeArea())
    }

    private var bgColor: Color {
        if oled && scheme == .dark {
            return .black
        }
        return Color(uiColor: .systemGroupedBackground)
    }
}

extension View {
    func omniCard(oled: Bool = false, padding: CGFloat = 16) -> some View {
        modifier(OmniCardModifier(oled: oled, padding: padding))
    }

    func omniBackground(oled: Bool = false) -> some View {
        modifier(OmniBackgroundModifier(oled: oled))
    }
}

struct IconBadge: View {
    let systemName: String
    let colors: [Color]
    var size: CGFloat = 40

    init(systemName: String, color: Color, size: CGFloat = 40) {
        self.systemName = systemName
        self.colors = [color, color.opacity(0.75)]
        self.size = size
    }

    init(systemName: String, colors: [Color], size: CGFloat = 40) {
        self.systemName = systemName
        self.colors = colors
        self.size = size
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: systemName)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

struct MetricTile: View {
    let title: String
    let value: String
    var subtitle: String? = nil
    let color: Color
    var oled: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .omniCard(oled: oled, padding: 12)
    }
}

struct EmptyStateCard: View {
    let systemName: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemName)
                .font(.system(size: 38))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(28)
    }
}

struct SectionLabel: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 4)
    }
}
