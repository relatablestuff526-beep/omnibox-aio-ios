import SwiftUI

struct WeatherView: View {
    struct WeatherData {
        let city: String
        let tempC: Double
        let humidity: Int
        let windKmh: Double
        let code: Int
        let daily: [(day: String, maxC: Double, minC: Double, uv: Double)]
    }

    @State private var cityQuery = "San Francisco"
    @State private var weather: WeatherData?
    @State private var useFahrenheit = true
    @State private var isLoading = false
    @State private var statusMsg = "Powered by free no-key Open-Meteo API."

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    TextField("City name…", text: $cityQuery)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.search)
                        .onSubmit { Task { await fetchWeather() } }
                    Button("Go") { Task { await fetchWeather() } }.buttonStyle(.borderedProminent)
                }

                Toggle("Show °F", isOn: $useFahrenheit).omniCard(padding: 12)

                if isLoading {
                    ProgressView("Loading forecast…").padding()
                } else if let w = weather {
                    VStack(spacing: 10) {
                        Text(w.city).font(.title2.bold())
                        Text(formatTemp(w.tempC)).font(.system(size: 60, weight: .bold, design: .rounded))
                        Text(weatherDesc(w.code)).font(.headline).foregroundStyle(.secondary)
                        HStack(spacing: 20) {
                            Label("\(w.humidity)%", systemImage: "humidity.fill")
                            Label(String(format: "%.1f km/h", w.windKmh), systemImage: "wind")
                        }.font(.subheadline)
                    }
                    .frame(maxWidth: .infinity)
                    .omniCard(padding: 20)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("7-Day Forecast").font(.headline)
                        ForEach(w.daily, id: \.day) { d in
                            HStack {
                                Text(d.day).font(.subheadline).frame(width: 90, alignment: .leading)
                                Text("UV \(String(format: "%.1f", d.uv))").font(.caption).foregroundStyle(.orange)
                                Spacer()
                                Text("\(formatTemp(d.minC)) / \(formatTemp(d.maxC))").font(.subheadline.weight(.semibold).monospacedDigit())
                            }
                            Divider()
                        }
                    }
                    .omniCard()
                } else {
                    EmptyStateCard(systemName: "sun.max", title: "Live Weather", message: statusMsg) {
                        Task { await fetchWeather() }
                    }
                }
            }
            .padding()
        }
        .omniBackground()
    }

    private func formatTemp(_ c: Double) -> String {
        useFahrenheit ? String(format: "%.0f°F", c * 9 / 5 + 32) : String(format: "%.0f°C", c)
    }

    private func weatherDesc(_ code: Int) -> String {
        switch code {
        case 0: return "Clear sky"
        case 1, 2, 3: return "Partly cloudy"
        case 45, 48: return "Foggy"
        case 51...67: return "Rain / Drizzle"
        case 71...77: return "Snow"
        case 80...82: return "Rain showers"
        case 95...99: return "Thunderstorm"
        default: return "Mixed conditions"
        }
    }

    private func fetchWeather() async {
        let q = cityQuery.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty, let encoded = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let geoURL = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(encoded)&count=1") else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let (gData, _) = try await URLSession.shared.data(from: geoURL)
            struct GeoResp: Decodable {
                struct Hit: Decodable { let name: String; let latitude: Double; let longitude: Double }
                let results: [Hit]?
            }
            let geo = try JSONDecoder().decode(GeoResp.self, from: gData)
            guard let hit = geo.results?.first else {
                statusMsg = "City not found."
                weather = nil
                return
            }
            let wURLStr = "https://api.open-meteo.com/v1/forecast?latitude=\(hit.latitude)&longitude=\(hit.longitude)&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code&daily=temperature_2m_max,temperature_2m_min,uv_index_max&timezone=auto"
            guard let wURL = URL(string: wURLStr) else { return }
            let (wData, _) = try await URLSession.shared.data(from: wURL)
            struct WResp: Decodable {
                struct Cur: Decodable {
                    let temperature_2m: Double
                    let relative_humidity_2m: Int
                    let wind_speed_10m: Double
                    let weather_code: Int
                }
                struct Daily: Decodable {
                    let time: [String]
                    let temperature_2m_max: [Double]
                    let temperature_2m_min: [Double]
                    let uv_index_max: [Double]
                }
                let current: Cur
                let daily: Daily
            }
            let wr = try JSONDecoder().decode(WResp.self, from: wData)
            var days: [(String, Double, Double, Double)] = []
            for i in 0..<min(7, wr.daily.time.count) {
                days.append((
                    wr.daily.time[i],
                    wr.daily.temperature_2m_max[i],
                    wr.daily.temperature_2m_min[i],
                    wr.daily.uv_index_max[i]
                ))
            }
            weather = WeatherData(
                city: hit.name,
                tempC: wr.current.temperature_2m,
                humidity: wr.current.relative_humidity_2m,
                windKmh: wr.current.wind_speed_10m,
                code: wr.current.weather_code,
                daily: days
            )
            statusMsg = "Updated"
        } catch {
            statusMsg = "Offline or network unreachable."
        }
    }
}
