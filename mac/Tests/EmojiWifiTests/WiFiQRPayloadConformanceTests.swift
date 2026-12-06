import XCTest
@testable import EmojiWifi

/// Runs the shared monorepo vectors (core/vectors/wifi-payload.json) against
/// the macOS implementation, keeping it behavior-identical to the Windows
/// and any future ports. See core/spec.md.
final class WiFiQRPayloadConformanceTests: XCTestCase {
    private struct Vectors: Decodable {
        let build: [BuildCase]
        let parse: [ParseCase]
    }

    private struct BuildCase: Decodable {
        let name: String
        let ssid: String
        let password: String
        let authType: String
        let hidden: Bool
        let payload: String
    }

    private struct ParseCase: Decodable {
        let name: String
        let payload: String
        let ssid: String?
        let password: String?
    }

    private func loadVectors() throws -> Vectors {
        // <repo>/mac/Tests/EmojiWifiTests/<this file> → walk up to <repo>
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { url.deleteLastPathComponent() }
        url.appendPathComponent("core")
        url.appendPathComponent("vectors")
        url.appendPathComponent("wifi-payload.json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(Vectors.self, from: data)
    }

    func testBuildCases() throws {
        let vectors = try loadVectors()
        XCTAssertEqual(vectors.build.count, 5, "expected the full shared vector set")
        for case_ in vectors.build {
            let payload = WiFiQRPayload.build(
                ssid: case_.ssid,
                password: case_.password,
                authType: case_.authType,
                hidden: case_.hidden
            )
            XCTAssertEqual(payload, case_.payload, "build case: \(case_.name)")
        }
    }

    func testParseCases() throws {
        let vectors = try loadVectors()
        XCTAssertEqual(vectors.parse.count, 6, "expected the full shared vector set")
        for case_ in vectors.parse {
            let parsed = WiFiQRPayload.parse(case_.payload)
            XCTAssertEqual(parsed.ssid, case_.ssid, "parse case: \(case_.name)")
            XCTAssertEqual(parsed.password, case_.password, "parse case: \(case_.name)")
        }
    }
}
