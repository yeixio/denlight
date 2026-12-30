import Foundation

/// Where Denlight Server keeps things, and the environment the server runs in.
public struct ServerLayout {
    public var dataDir: URL
    public var logFile: URL
    public var envFile: URL
    public var ffmpeg: URL
    public var ffprobe: URL

    public init(dataDir: URL, logFile: URL, envFile: URL, ffmpeg: URL, ffprobe: URL) {
        self.dataDir = dataDir
        self.logFile = logFile
        self.envFile = envFile
        self.ffmpeg = ffmpeg
        self.ffprobe = ffprobe
    }

    /// Moves the folders of Matinee Server, as the app was called before the
    /// project was renamed, to Denlight Server's places when those aren't
    /// there yet, and its advanced settings file to denlight.env. The
    /// database keeps its matinee.db name, which the server still opens.
    public static func moveFromMatinee(home: URL, files: FileManager = .default) {
        let pairs = [
            ("Library/Application Support/Matinee Server", "Library/Application Support/Denlight Server"),
            ("Library/Logs/Matinee Server", "Library/Logs/Denlight Server"),
        ]
        for (old, new) in pairs {
            let from = home.appendingPathComponent(old, isDirectory: true)
            let to = home.appendingPathComponent(new, isDirectory: true)
            guard files.fileExists(atPath: from.path), !files.fileExists(atPath: to.path) else { continue }
            try? files.moveItem(at: from, to: to)
        }
        let support = home.appendingPathComponent(pairs[0].1, isDirectory: true)
        let oldEnv = support.appendingPathComponent("matinee.env")
        let env = support.appendingPathComponent("denlight.env")
        if files.fileExists(atPath: oldEnv.path), !files.fileExists(atPath: env.path) {
            try? files.moveItem(at: oldEnv, to: env)
        }
    }

    /// ~/Library/Application Support/Denlight Server and
    /// ~/Library/Logs/Denlight Server, with FFmpeg from the app bundle.
    public static func standard(home: URL, executables: URL) -> ServerLayout {
        let support = home.appendingPathComponent("Library/Application Support/Denlight Server", isDirectory: true)
        return ServerLayout(
            dataDir: support,
            logFile: home.appendingPathComponent("Library/Logs/Denlight Server/denlight.log"),
            envFile: support.appendingPathComponent("denlight.env"),
            ffmpeg: executables.appendingPathComponent("ffmpeg"),
            ffprobe: executables.appendingPathComponent("ffprobe")
        )
    }
}

public enum ServerEnvironment {
    /// The server's environment: the app's own, then the app's choices, then
    /// the advanced settings file, which wins.
    public static func build(base: [String: String], layout: ServerLayout, port: Int, serverName: String, envFile: [String: String]) -> [String: String] {
        var env = base
        env["DENLIGHT_DATA_DIR"] = layout.dataDir.path
        env["DENLIGHT_FFMPEG"] = layout.ffmpeg.path
        env["DENLIGHT_FFPROBE"] = layout.ffprobe.path
        env["DENLIGHT_ADDR"] = ":\(port)"
        // The library picker starts at the top, so /Volumes (network shares
        // and drives) and the home folder are both a click away.
        env["DENLIGHT_MEDIA_ROOT"] = "/"
        let name = serverName.trimmingCharacters(in: .whitespaces)
        if !name.isEmpty { env["DENLIGHT_SERVER_NAME"] = name }
        // Settings written before the rename use MATINEE_ names; they still
        // win over the app's choices, under their new names.
        for (key, value) in envFile {
            if key.hasPrefix("MATINEE_") {
                env["DENLIGHT_" + key.dropFirst("MATINEE_".count)] = value
            } else {
                env[key] = value
            }
        }
        return env
    }

    /// The port the server will listen on, from DENLIGHT_ADDR (":7171",
    /// "0.0.0.0:7171") or the default.
    public static func port(of env: [String: String], default fallback: Int) -> Int {
        guard let addr = env["DENLIGHT_ADDR"] ?? env["MATINEE_ADDR"], let colon = addr.lastIndex(of: ":"),
              let port = Int(addr[addr.index(after: colon)...]), (1...65535).contains(port) else { return fallback }
        return port
    }
}

public enum LogFile {
    /// Moves a log over maxBytes to <name>.1 (replacing the old one), so the
    /// log never grows without end.
    public static func rotate(_ url: URL, maxBytes: Int, fileManager: FileManager = .default) {
        guard let size = (try? fileManager.attributesOfItem(atPath: url.path))?[.size] as? Int, size > maxBytes else { return }
        let old = url.appendingPathExtension("1")
        try? fileManager.removeItem(at: old)
        try? fileManager.moveItem(at: url, to: old)
    }

    /// The last lines of a log, for saying why the server stopped.
    public static func tail(_ url: URL, lines: Int, maxBytes: Int = 16384) -> [String] {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? handle.close() }
        let end = (try? handle.seekToEnd()) ?? 0
        try? handle.seek(toOffset: end > UInt64(maxBytes) ? end - UInt64(maxBytes) : 0)
        let data = (try? handle.readToEnd()) ?? Data()
        let text = String(decoding: data, as: UTF8.self)
        return Array(text.split(whereSeparator: \.isNewline).suffix(lines).map(String.init))
    }
}

/// Network shares Denlight Server reconnects before starting the server.
public enum ShareURL {
    /// Turns what someone typed ("nas.local/Movies", "smb://nas/Movies",
    /// "\\\\nas\\Movies") into an smb:// URL, or nil when it isn't one.
    public static func normalize(_ input: String) -> URL? {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return nil }
        if text.hasPrefix("\\\\") {
            text = "smb://" + text.dropFirst(2).replacingOccurrences(of: "\\", with: "/")
        }
        if !text.contains("://") { text = "smb://" + text }
        guard let url = URL(string: text) ?? URL(string: text.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed) ?? ""),
              let scheme = url.scheme?.lowercased(), ["smb", "afp", "nfs"].contains(scheme),
              let host = url.host, !host.isEmpty, url.path.count > 1 else { return nil }
        return url
    }
}
