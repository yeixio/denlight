import XCTest
@testable import DenlightServerCore

final class CoreTests: XCTestCase {
    func testEnvFile() {
        let env = EnvFile.parse("""
        # comment
        DENLIGHT_TMDB_KEY=abc

        export DENLIGHT_SCAN_INTERVAL = 5m
        DENLIGHT_SERVER_NAME="Living room"
        DENLIGHT_PUBLIC_URL='https://x.example.com'
        not a setting
        BAD KEY=1
        #DENLIGHT_ADDR=:1
        """)
        XCTAssertEqual(env, [
            "DENLIGHT_TMDB_KEY": "abc",
            "DENLIGHT_SCAN_INTERVAL": "5m",
            "DENLIGHT_SERVER_NAME": "Living room",
            "DENLIGHT_PUBLIC_URL": "https://x.example.com",
        ])
        XCTAssertEqual(EnvFile.parse(EnvFile.template), [:])
    }

    func testEnvironment() {
        let layout = ServerLayout.standard(home: URL(fileURLWithPath: "/Users/sam"), executables: URL(fileURLWithPath: "/Applications/Denlight Server.app/Contents/MacOS"))
        var env = ServerEnvironment.build(base: ["HOME": "/Users/sam"], layout: layout, port: 7272, serverName: " Den ", envFile: [:])
        XCTAssertEqual(env["DENLIGHT_DATA_DIR"], "/Users/sam/Library/Application Support/Denlight Server")
        XCTAssertEqual(env["DENLIGHT_FFMPEG"], "/Applications/Denlight Server.app/Contents/MacOS/ffmpeg")
        XCTAssertEqual(env["DENLIGHT_ADDR"], ":7272")
        XCTAssertEqual(env["DENLIGHT_SERVER_NAME"], "Den")
        XCTAssertEqual(env["HOME"], "/Users/sam")
        XCTAssertEqual(ServerEnvironment.port(of: env, default: 7171), 7272)

        env = ServerEnvironment.build(base: [:], layout: layout, port: 7171, serverName: "", envFile: ["DENLIGHT_ADDR": "0.0.0.0:8080"])
        XCTAssertNil(env["DENLIGHT_SERVER_NAME"])
        XCTAssertEqual(ServerEnvironment.port(of: env, default: 7171), 8080)
        XCTAssertEqual(ServerEnvironment.port(of: ["DENLIGHT_ADDR": "nonsense"], default: 7171), 7171)

        // A settings file from before the rename still wins.
        env = ServerEnvironment.build(base: [:], layout: layout, port: 7171, serverName: "Den", envFile: ["MATINEE_ADDR": ":8181", "MATINEE_SERVER_NAME": "Attic"])
        XCTAssertEqual(env["DENLIGHT_ADDR"], ":8181")
        XCTAssertEqual(env["DENLIGHT_SERVER_NAME"], "Attic")
        XCTAssertNil(env["MATINEE_ADDR"])
    }

    func testMoveFromMatinee() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let old = home.appendingPathComponent("Library/Application Support/Matinee Server", isDirectory: true)
        try FileManager.default.createDirectory(at: old, withIntermediateDirectories: true)
        try Data("MATINEE_ADDR=:8080\n".utf8).write(to: old.appendingPathComponent("matinee.env"))
        try Data().write(to: old.appendingPathComponent("matinee.db"))
        ServerLayout.moveFromMatinee(home: home)
        let new = home.appendingPathComponent("Library/Application Support/Denlight Server", isDirectory: true)
        XCTAssertTrue(FileManager.default.fileExists(atPath: new.appendingPathComponent("denlight.env").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: new.appendingPathComponent("matinee.db").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: old.path))
    }

    func testShareURL() {
        XCTAssertEqual(ShareURL.normalize("nas.local/Movies")?.absoluteString, "smb://nas.local/Movies")
        XCTAssertEqual(ShareURL.normalize(" smb://nas/Media ")?.absoluteString, "smb://nas/Media")
        XCTAssertEqual(ShareURL.normalize("\\\\nas\\TV")?.absoluteString, "smb://nas/TV")
        XCTAssertEqual(ShareURL.normalize("smb://nas/My Films")?.host, "nas")
        XCTAssertNil(ShareURL.normalize("nas.local"))
        XCTAssertNil(ShareURL.normalize("https://nas/Movies"))
        XCTAssertNil(ShareURL.normalize(""))
    }

    func testLogRotateAndTail() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let log = dir.appendingPathComponent("denlight.log")
        try "one\ntwo\nthree\n".write(to: log, atomically: true, encoding: .utf8)
        XCTAssertEqual(LogFile.tail(log, lines: 2), ["two", "three"])
        LogFile.rotate(log, maxBytes: 100)
        XCTAssertTrue(FileManager.default.fileExists(atPath: log.path))
        LogFile.rotate(log, maxBytes: 4)
        XCTAssertFalse(FileManager.default.fileExists(atPath: log.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: log.appendingPathExtension("1").path))
    }
}
