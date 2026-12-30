import Foundation

enum UnitCategory: String, CaseIterable, Identifiable {
    case length = "Length"
    case weight = "Weight"
    case volume = "Volume"
    case temperature = "Temperature"
    case area = "Area"
    case speed = "Speed"
    case time = "Time"
    case data = "Data"
    case pressure = "Pressure"
    case energy = "Energy"
    case power = "Power"
    case fuel = "Fuel Economy"
    case angle = "Angle"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .length: return "ruler"
        case .weight: return "scalemass"
        case .volume: return "drop.fill"
        case .temperature: return "thermometer"
        case .area: return "square.dashed"
        case .speed: return "gauge.with.dots.needle.67percent"
        case .time: return "clock"
        case .data: return "internaldrive"
        case .pressure: return "barometer"
        case .energy: return "bolt.fill"
        case .power: return "powerplug"
        case .fuel: return "fuelpump"
        case .angle: return "angle"
        }
    }

    var units: [UnitItem] {
        switch self {
        case .length:
            return [
                UnitItem(name: "Meter", abbr: "m", factor: 1),
                UnitItem(name: "Kilometer", abbr: "km", factor: 1000),
                UnitItem(name: "Centimeter", abbr: "cm", factor: 0.01),
                UnitItem(name: "Millimeter", abbr: "mm", factor: 0.001),
                UnitItem(name: "Mile", abbr: "mi", factor: 1609.344),
                UnitItem(name: "Yard", abbr: "yd", factor: 0.9144),
                UnitItem(name: "Foot", abbr: "ft", factor: 0.3048),
                UnitItem(name: "Inch", abbr: "in", factor: 0.0254),
                UnitItem(name: "Nautical Mile", abbr: "nmi", factor: 1852)
            ]
        case .weight:
            return [
                UnitItem(name: "Kilogram", abbr: "kg", factor: 1),
                UnitItem(name: "Gram", abbr: "g", factor: 0.001),
                UnitItem(name: "Milligram", abbr: "mg", factor: 1e-6),
                UnitItem(name: "Metric Ton", abbr: "t", factor: 1000),
                UnitItem(name: "Pound", abbr: "lb", factor: 0.45359237),
                UnitItem(name: "Ounce", abbr: "oz", factor: 0.028349523125),
                UnitItem(name: "Stone", abbr: "st", factor: 6.35029318)
            ]
        case .volume:
            return [
                UnitItem(name: "Liter", abbr: "L", factor: 1),
                UnitItem(name: "Milliliter", abbr: "mL", factor: 0.001),
                UnitItem(name: "Cubic Meter", abbr: "m³", factor: 1000),
                UnitItem(name: "US Gallon", abbr: "gal", factor: 3.785411784),
                UnitItem(name: "US Quart", abbr: "qt", factor: 0.946352946),
                UnitItem(name: "US Pint", abbr: "pt", factor: 0.473176473),
                UnitItem(name: "US Cup", abbr: "cup", factor: 0.2365882365),
                UnitItem(name: "US Fluid Oz", abbr: "fl oz", factor: 0.0295735296),
                UnitItem(name: "Tablespoon", abbr: "tbsp", factor: 0.0147867648),
                UnitItem(name: "Teaspoon", abbr: "tsp", factor: 0.0049289216)
            ]
        case .temperature:
            return [
                UnitItem(name: "Celsius", abbr: "°C", factor: 1),
                UnitItem(name: "Fahrenheit", abbr: "°F", factor: 1),
                UnitItem(name: "Kelvin", abbr: "K", factor: 1)
            ]
        case .area:
            return [
                UnitItem(name: "Square Meter", abbr: "m²", factor: 1),
                UnitItem(name: "Square Kilometer", abbr: "km²", factor: 1_000_000),
                UnitItem(name: "Square Foot", abbr: "ft²", factor: 0.09290304),
                UnitItem(name: "Square Inch", abbr: "in²", factor: 0.00064516),
                UnitItem(name: "Acre", abbr: "ac", factor: 4046.8564224),
                UnitItem(name: "Hectare", abbr: "ha", factor: 10_000)
            ]
        case .speed:
            return [
                UnitItem(name: "Meters/sec", abbr: "m/s", factor: 1),
                UnitItem(name: "Kilometers/hr", abbr: "km/h", factor: 1 / 3.6),
                UnitItem(name: "Miles/hr", abbr: "mph", factor: 0.44704),
                UnitItem(name: "Knot", abbr: "kn", factor: 0.5144444444),
                UnitItem(name: "Mach", abbr: "Ma", factor: 343)
            ]
        case .time:
            return [
                UnitItem(name: "Second", abbr: "s", factor: 1),
                UnitItem(name: "Millisecond", abbr: "ms", factor: 0.001),
                UnitItem(name: "Minute", abbr: "min", factor: 60),
                UnitItem(name: "Hour", abbr: "hr", factor: 3600),
                UnitItem(name: "Day", abbr: "d", factor: 86_400),
                UnitItem(name: "Week", abbr: "wk", factor: 604_800),
                UnitItem(name: "Year (365d)", abbr: "yr", factor: 31_536_000)
            ]
        case .data:
            return [
                UnitItem(name: "Byte", abbr: "B", factor: 1),
                UnitItem(name: "Kilobyte (SI)", abbr: "KB", factor: 1_000),
                UnitItem(name: "Megabyte (SI)", abbr: "MB", factor: 1_000_000),
                UnitItem(name: "Gigabyte (SI)", abbr: "GB", factor: 1_000_000_000),
                UnitItem(name: "Terabyte (SI)", abbr: "TB", factor: 1_000_000_000_000),
                UnitItem(name: "Kibibyte", abbr: "KiB", factor: 1024),
                UnitItem(name: "Mebibyte", abbr: "MiB", factor: 1_048_576),
                UnitItem(name: "Gibibyte", abbr: "GiB", factor: 1_073_741_824),
                UnitItem(name: "Bit", abbr: "b", factor: 0.125)
            ]
        case .pressure:
            return [
                UnitItem(name: "Pascal", abbr: "Pa", factor: 1),
                UnitItem(name: "Kilopascal", abbr: "kPa", factor: 1000),
                UnitItem(name: "Bar", abbr: "bar", factor: 100_000),
                UnitItem(name: "PSI", abbr: "psi", factor: 6894.75729),
                UnitItem(name: "Atmosphere", abbr: "atm", factor: 101_325),
                UnitItem(name: "mmHg (Torr)", abbr: "mmHg", factor: 133.322368)
            ]
        case .energy:
            return [
                UnitItem(name: "Joule", abbr: "J", factor: 1),
                UnitItem(name: "Kilojoule", abbr: "kJ", factor: 1000),
                UnitItem(name: "Calorie (kcal)", abbr: "kcal", factor: 4184),
                UnitItem(name: "Watt-hour", abbr: "Wh", factor: 3600),
                UnitItem(name: "Kilowatt-hour", abbr: "kWh", factor: 3_600_000),
                UnitItem(name: "BTU", abbr: "BTU", factor: 1055.05585)
            ]
        case .power:
            return [
                UnitItem(name: "Watt", abbr: "W", factor: 1),
                UnitItem(name: "Kilowatt", abbr: "kW", factor: 1000),
                UnitItem(name: "Megawatt", abbr: "MW", factor: 1_000_000),
                UnitItem(name: "Horsepower (mech)", abbr: "hp", factor: 745.699872)
            ]
        case .fuel:
            return [
                UnitItem(name: "US MPG", abbr: "mpg", factor: 1),
                UnitItem(name: "UK MPG", abbr: "mpg UK", factor: 1),
                UnitItem(name: "km / Liter", abbr: "km/L", factor: 1),
                UnitItem(name: "Liters / 100 km", abbr: "L/100km", factor: 1)
            ]
        case .angle:
            return [
                UnitItem(name: "Degree", abbr: "°", factor: 1),
                UnitItem(name: "Radian", abbr: "rad", factor: 180.0 / .pi),
                UnitItem(name: "Gradian", abbr: "grad", factor: 0.9),
                UnitItem(name: "Turn", abbr: "rev", factor: 360)
            ]
        }
    }
}

struct UnitItem: Identifiable, Hashable {
    var id: String { abbr }
    let name: String
    let abbr: String
    let factor: Double
}

enum ConvertersEngine {
    static func convert(value: Double, from: UnitItem, to: UnitItem, category: UnitCategory) -> Double {
        if from.abbr == to.abbr { return value }
        if category == .temperature {
            let celsius: Double
            switch from.abbr {
            case "°F": celsius = (value - 32) * 5 / 9
            case "K": celsius = value - 273.15
            default: celsius = value
            }
            switch to.abbr {
            case "°F": return celsius * 9 / 5 + 32
            case "K": return celsius + 273.15
            default: return celsius
            }
        }
        if category == .fuel {
            guard value > 0 else { return 0 }
            let kml: Double
            switch from.abbr {
            case "mpg": kml = value * 0.425143707
            case "mpg UK": kml = value * 0.35400619
            case "L/100km": kml = 100.0 / value
            default: kml = value
            }
            switch to.abbr {
            case "mpg": return kml / 0.425143707
            case "mpg UK": return kml / 0.35400619
            case "L/100km": return kml > 0 ? 100.0 / kml : 0
            default: return kml
            }
        }
        return value * from.factor / to.factor
    }

    // Offline baseline USD rates (updated via Frankfurter API when online)
    static let fallbackUSDRates: [String: Double] = [
        "USD": 1.0, "EUR": 0.92, "GBP": 0.79, "JPY": 154.0, "CAD": 1.40,
        "AUD": 1.54, "CHF": 0.88, "CNY": 7.24, "INR": 84.5, "MXN": 20.3,
        "BRL": 5.8, "KRW": 1390.0, "SEK": 10.9, "NOK": 11.0, "SGD": 1.34,
        "NZD": 1.69, "HKD": 7.78, "ZAR": 18.1, "PLN": 4.02, "TRY": 34.6
    ]

    static func convertCurrency(amount: Double, from: String, to: String, ratesUSD: [String: Double]) -> Double {
        guard let fromRate = ratesUSD[from], let toRate = ratesUSD[to], fromRate > 0 else { return 0 }
        return (amount / fromRate) * toRate
    }

    static func businessDays(between start: Date, and end: Date) -> Int {
        let cal = Calendar.current
        let s = cal.startOfDay(for: min(start, end))
        let e = cal.startOfDay(for: max(start, end))
        var count = 0
        var cur = s
        while cur < e {
            let wd = cal.component(.weekday, from: cur)
            if wd != 1 && wd != 7 { count += 1 }
            cur = cal.date(byAdding: .day, value: 1, to: cur) ?? e
        }
        return start <= end ? count : -count
    }

    static func addBusinessDays(_ days: Int, to start: Date) -> Date {
        let cal = Calendar.current
        var remaining = abs(days)
        let step = days >= 0 ? 1 : -1
        var cur = cal.startOfDay(for: start)
        while remaining > 0 {
            cur = cal.date(byAdding: .day, value: step, to: cur) ?? cur
            let wd = cal.component(.weekday, from: cur)
            if wd != 1 && wd != 7 { remaining -= 1 }
        }
        return cur
    }

    static func ageComponents(from birth: Date, to now: Date = Date()) -> DateComponents {
        Calendar.current.dateComponents([.year, .month, .day], from: birth, to: now)
    }

    static func percentChange(from oldValue: Double, to newValue: Double) -> Double {
        guard abs(oldValue) > 1e-12 else { return 0 }
        return ((newValue - oldValue) / oldValue) * 100.0
    }

    static func aspectRatioSimplified(width: Int, height: Int) -> String {
        guard width > 0, height > 0 else { return "0:0" }
        let g = gcd(width, height)
        return "\(width / g):\(height / g)"
    }

    static func gcd(_ a: Int, _ b: Int) -> Int {
        var x = abs(a), y = abs(b)
        while y != 0 { let t = y; y = x % y; x = t }
        return max(1, x)
    }
}
