import Foundation

/// The CLI's `cursorSync` switch in `~/.config/codeburn/config.json` (absent
/// means on), written under the same flock as `CLIClaudeConfig`.
enum CLICursorSyncConfig {
    static let defaultDir = (NSHomeDirectory() as NSString).appendingPathComponent(".config/codeburn")
    static let defaultIntervalMinutes = 60
    static let minIntervalMinutes = 1
    static let maxIntervalMinutes = 24 * 60
    static let presetIntervalMinutes = [1, 5, 15, 30, 60]

    static func load(configDir: String = defaultDir) -> Bool {
        guard
            let json = loadJSON(configDir: configDir)
        else {
            return true
        }
        return (json["cursorSync"] as? Bool) != false
    }

    static func resolveIntervalMinutes(_ value: Any?) -> Int {
        let number: Double?
        if let n = value as? NSNumber {
            number = n.doubleValue
        } else if let int = value as? Int {
            number = Double(int)
        } else if let double = value as? Double {
            number = double
        } else if let string = value as? String {
            number = Double(string)
        } else {
            number = nil
        }
        guard let number, number.isFinite else { return defaultIntervalMinutes }
        return min(maxIntervalMinutes, max(minIntervalMinutes, Int(number.rounded())))
    }

    static func loadIntervalMinutes(configDir: String = defaultDir) -> Int {
        resolveIntervalMinutes(loadJSON(configDir: configDir)?["cursorSyncIntervalMinutes"])
    }

    /// On clears the key, matching the CLI default. A config that exists but does
    /// not parse is left alone rather than replaced.
    static func persist(enabled: Bool, configDir: String = defaultDir) throws {
        try mutate(configDir: configDir) { config in
            if enabled {
                config.removeValue(forKey: "cursorSync")
            } else {
                config["cursorSync"] = false
            }
        }
    }

    /// Default 60 minutes clears the key, matching the CLI.
    static func persistInterval(minutes: Int, configDir: String = defaultDir) throws {
        let resolved = resolveIntervalMinutes(minutes)
        try mutate(configDir: configDir) { config in
            if resolved == defaultIntervalMinutes {
                config.removeValue(forKey: "cursorSyncIntervalMinutes")
            } else {
                config["cursorSyncIntervalMinutes"] = resolved
            }
        }
    }

    private static func loadJSON(configDir: String) -> [String: Any]? {
        guard
            let data = try? SafeFile.read(from: (configDir as NSString).appendingPathComponent("config.json")),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return nil
        }
        return json
    }

    private static func mutate(configDir: String, _ body: (inout [String: Any]) -> Void) throws {
        let configPath = (configDir as NSString).appendingPathComponent("config.json")
        try SafeFile.withExclusiveLock(at: (configDir as NSString).appendingPathComponent(".config.lock")) {
            var config: [String: Any] = [:]
            if FileManager.default.fileExists(atPath: configPath) {
                guard let parsed = try JSONSerialization.jsonObject(with: SafeFile.read(from: configPath)) as? [String: Any] else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                config = parsed
            }
            body(&config)
            let data = try JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .sortedKeys])
            try SafeFile.write(data, to: configPath, mode: 0o600)
        }
    }
}
