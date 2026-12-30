import Darwin
import SwiftUI

struct DevToolsView: View {
    enum Tool: String, CaseIterable, Identifiable {
        case network = "Net & IP", json = "JSON", regex = "Regex", diff = "Diff", generators = "Gen", cron = "Cron", ascii = "ASCII"
        var id: String { rawValue }
    }

    @State private var tool: Tool = .json

    // Network
    @State private var localIP = "Tap Refresh"
    @State private var publicIP = "—"
    @State private var pingURL = "https://www.apple.com"
    @State private var pingResult = ""

    // JSON
    @State private var jsonInput = #"{"app":"OmniBox","offline":true,"hubs":7}"#
    @State private var jsonOutput = ""
    @State private var jsonError: String?

    // Regex
    @State private var regexPattern = #"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b"#
    @State private var regexText = "Contact hello@omnibox.app or support@example.org today!"

    // Diff
    @State private var diffOld = "alpha\nbeta\ngamma"
    @State private var diffNew = "alpha\nBETA\ngamma\ndelta"

    // Generators
    @State private var generatedUUID = UUID().uuidString
    @State private var generatedULID = DevToolsEngine.generateULID()
    @State private var loremOutput = ""

    // Cron
    @State private var cronExpr = "0 9 * * 1-5"

    var body: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Tool.allCases) { t in
                        Button {
                            tool = t; Haptics.select()
                        } label: {
                            Text(t.rawValue).font(.caption.weight(.semibold))
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(tool == t ? Color.accentColor : Color(uiColor: .secondarySystemBackground), in: Capsule())
                                .foregroundStyle(tool == t ? Color.white : Color.primary)
                        }.buttonStyle(.plain)
                    }
                }.padding(.horizontal)
            }

            ScrollView {
                VStack(spacing: 14) {
                    switch tool {
                    case .network: networkCard
                    case .json: jsonCard
                    case .regex: regexCard
                    case .diff: diffCard
                    case .generators: generatorsCard
                    case .cron: cronCard
                    case .ascii: asciiCard
                    }
                }.padding()
            }
        }
        .omniBackground()
        .onAppear { localIP = getLocalIPAddress() }
    }

    private var networkCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            LabeledContent("Local Interface IP", value: localIP)
            LabeledContent("Public IP", value: publicIP)
            HStack {
                Button("Refresh Local") { localIP = getLocalIPAddress() }.buttonStyle(.bordered)
                Button("Fetch Public IP") { Task { await fetchPublicIP() } }.buttonStyle(.borderedProminent)
            }
            Divider()
            Text("HTTP Latency Checker").font(.headline)
            HStack {
                TextField("https://…", text: $pingURL).textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled().textInputAutocapitalization(.never)
                Button("Ping") { Task { await pingHTTP() } }.buttonStyle(.borderedProminent)
            }
            if !pingResult.isEmpty { Text(pingResult).font(.caption.monospaced()) }
        }.omniCard()
    }

    private var jsonCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("JSON Formatter & Validator").font(.headline)
            TextEditor(text: $jsonInput).frame(minHeight: 130).font(.caption.monospaced())
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.25)))
            HStack {
                Button("Prettify") { runJSON(pretty: true) }.buttonStyle(.borderedProminent)
                Button("Minify") { runJSON(pretty: false) }.buttonStyle(.bordered)
                if !jsonOutput.isEmpty { CopyButton(text: jsonOutput, label: "Copy").buttonStyle(.bordered) }
            }
            if let jsonError { Text(jsonError).font(.caption).foregroundStyle(.red) }
            if !jsonOutput.isEmpty {
                Text(jsonOutput).font(.caption.monospaced()).textSelection(.enabled)
                    .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
            }
        }.omniCard()
    }

    private var regexCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Regex Tester").font(.headline)
            TextField("Pattern", text: $regexPattern).textFieldStyle(.roundedBorder)
                .autocorrectionDisabled().textInputAutocapitalization(.never).font(.caption.monospaced())
            TextEditor(text: $regexText).frame(minHeight: 90).font(.caption.monospaced())
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.25)))
            switch DevToolsEngine.regexTest(pattern: regexPattern, text: regexText) {
            case .success(let items):
                Text("\(items.count) match(es)").font(.caption.bold()).foregroundStyle(.green)
                ForEach(items) { m in
                    Text("• \"\(m.match)\" (pos \(m.location))").font(.caption.monospaced())
                }
            case .failure(let err):
                Text(err.localizedDescription).font(.caption).foregroundStyle(.red)
            }
        }.omniCard()
    }

    private var diffCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Text Line Diff").font(.headline)
            TextEditor(text: $diffOld).frame(minHeight: 80).font(.caption.monospaced())
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.red.opacity(0.3)))
            TextEditor(text: $diffNew).frame(minHeight: 80).font(.caption.monospaced())
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.green.opacity(0.3)))
            ForEach(DevToolsEngine.diffLines(old: diffOld, new: diffNew)) { line in
                Text("\(line.kind == .added ? "+" : (line.kind == .removed ? "-" : " ")) \(line.text)")
                    .font(.caption.monospaced())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(line.kind == .added ? Color.green.opacity(0.18) : (line.kind == .removed ? Color.red.opacity(0.18) : Color.clear))
            }
        }.omniCard()
    }

    private var generatorsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("UUID v4").font(.headline)
            HStack {
                Text(generatedUUID).font(.caption.monospaced()).textSelection(.enabled)
                Spacer()
                CopyButton(text: generatedUUID, label: "").labelStyle(.iconOnly)
            }
            Button("New UUID") { generatedUUID = UUID().uuidString }.buttonStyle(.bordered)
            Divider()
            Text("ULID (Time-Sorted)").font(.headline)
            HStack {
                Text(generatedULID).font(.caption.monospaced()).textSelection(.enabled)
                Spacer()
                CopyButton(text: generatedULID, label: "").labelStyle(.iconOnly)
            }
            Button("New ULID") { generatedULID = DevToolsEngine.generateULID() }.buttonStyle(.bordered)
            Divider()
            Text("Lorem Ipsum").font(.headline)
            Button("Generate 2 Paragraphs") { loremOutput = DevToolsEngine.loremIpsum(paragraphs: 2) }.buttonStyle(.borderedProminent)
            if !loremOutput.isEmpty {
                Text(loremOutput).font(.caption).textSelection(.enabled)
                CopyButton(text: loremOutput, label: "Copy Text").buttonStyle(.bordered)
            }
        }.omniCard()
    }

    private var cronCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Cron Expression Explainer").font(.headline)
            TextField("0 9 * * 1-5", text: $cronExpr).textFieldStyle(.roundedBorder).font(.body.monospaced())
                .autocorrectionDisabled().textInputAutocapitalization(.never)
            Text(DevToolsEngine.explainCron(cronExpr)).font(.subheadline.weight(.semibold)).foregroundStyle(Color.accentColor)
            HStack {
                ForEach(["0 9 * * 1-5", "*/15 * * * *", "0 0 * * 0"], id: \.self) { ex in
                    Button(ex) { cronExpr = ex }.font(.caption2).buttonStyle(.bordered)
                }
            }
        }.omniCard()
    }

    private var asciiCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Printable ASCII Table (32–126)").font(.headline)
            ForEach(32...126, id: \.self) { code in
                let scalar = UnicodeScalar(code)!
                let ch = code == 32 ? "SPACE" : String(scalar)
                HStack {
                    Text(String(format: "%3d", code)).font(.caption.monospaced()).frame(width: 40, alignment: .leading)
                    Text(String(format: "0x%02X", code)).font(.caption.monospaced()).foregroundStyle(.secondary).frame(width: 50, alignment: .leading)
                    Text(ch).font(.subheadline.bold().monospaced())
                    Spacer()
                }
            }
        }.omniCard()
    }

    private func runJSON(pretty: Bool) {
        switch DevToolsEngine.formatJSON(jsonInput, pretty: pretty) {
        case .success(let s): jsonOutput = s; jsonError = nil
        case .failure(let e): jsonError = e.localizedDescription; jsonOutput = ""
        }
    }

    private func fetchPublicIP() async {
        guard let url = URL(string: "https://api.ipify.org?format=text") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            publicIP = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Error"
        } catch {
            publicIP = "Offline"
        }
    }

    private func pingHTTP() async {
        guard let url = URL(string: pingURL) else { pingResult = "Invalid URL"; return }
        let start = Date()
        do {
            let (_, resp) = try await URLSession.shared.data(from: url)
            let ms = Date().timeIntervalSince(start) * 1000
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            pingResult = String(format: "HTTP %d • %.0f ms", code, ms)
        } catch {
            pingResult = "Failed: \(error.localizedDescription)"
        }
    }

    private func getLocalIPAddress() -> String {
        var address = "Unavailable"
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        if getifaddrs(&ifaddr) == 0, let first = ifaddr {
            defer { freeifaddrs(ifaddr) }
            var ptr: UnsafeMutablePointer<ifaddrs>? = first
            while let current = ptr {
                let addr = current.pointee.ifa_addr.pointee
                if addr.sa_family == UInt8(AF_INET) {
                    let name = String(cString: current.pointee.ifa_name)
                    if name == "en0" || name == "en1" {
                        var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                        getnameinfo(current.pointee.ifa_addr, socklen_t(addr.sa_len), &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST)
                        address = String(cString: hostname)
                        break
                    }
                }
                ptr = current.pointee.ifa_next
            }
        }
        return address
    }
}
