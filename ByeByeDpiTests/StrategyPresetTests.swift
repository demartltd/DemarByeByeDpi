import XCTest
@testable import ByeByeDpi

final class StrategyPresetTests: XCTestCase {
    func testShortTitles() {
        XCTAssertEqual(StrategyPreset.rf1.shortTitle, "RU-1")
        XCTAssertEqual(StrategyPreset.rf2.shortTitle, "RU-2")
    }

    func testFlags() {
        XCTAssertEqual(StrategyPreset.rf1.flagEmoji, "🇷🇺")
        XCTAssertEqual(StrategyPreset.rf2.flagEmoji, "🇷🇺")
        XCTAssertTrue(StrategyPreset.custom.flagEmoji.isEmpty)
    }

    func testSanitizeDropsBannedFlags() {
        let args = TunnelConfig.sanitize(["-d1", "-S", "-f", "payload", "-a1", "-Y"])
        XCTAssertEqual(args, ["-d1", "-a1"])
    }
}
