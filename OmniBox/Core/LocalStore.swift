import Foundation

enum LocalStore {
    static var defaultDirectory: URL {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.temporaryDirectory
        let dir = base.appendingPathComponent("OmniBoxData", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func fileURL(for name: String, directory: URL? = nil) -> URL {
        let dir = directory ?? defaultDirectory
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent("\(name).json")
    }

    static func save<T: Encodable>(_ value: T, as name: String, directory: URL? = nil) {
        let url = fileURL(for: name, directory: directory)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            let data = try encoder.encode(value)
            try data.write(to: url, options: [.atomic])
        } catch {
            // Keep running cleanly without crashing if storage is temporarily unavailable
        }
    }

    static func load<T: Decodable>(_ type: T.Type, from name: String, directory: URL? = nil) -> T? {
        let url = fileURL(for: name, directory: directory)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    static func delete(_ name: String, directory: URL? = nil) {
        let url = fileURL(for: name, directory: directory)
        try? FileManager.default.removeItem(at: url)
    }
}
