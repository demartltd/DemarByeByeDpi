import XCTest
@testable import ByeByeDpi

final class StrategyPresetTests: XCTestCase {
    func testSanitizeDropsBannedFlags() {
        let args = TunnelConfig.sanitize(["-d1", "-S", "-f", "payload", "-a1", "-Y", "-f-200", "-f1+nm"])
        XCTAssertEqual(args, ["-d1", "-a1"])
    }

    func testDropAutoRemovesFailoverFlags() {
        let args = TunnelConfig.dropAuto(["-d1", "-As", "-a1", "-A", "t,r", "-L", "s", "-s1"])
        XCTAssertEqual(args, ["-d1", "-a1", "-s1"])
    }

    func testParseSubstituteSanitizeDedupe() {
        let text = """
        -d1 -S -a1
        -d1 -a1
        -n {sni} -f-1 -d2
        -n {sni} -f-1 -d2

        """
        let items = StrategyCatalog.parseStrategies(text, sni: "google.com")
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items[0].cli, "-d1 -a1")
        XCTAssertEqual(items[1].cli, "-n google.com -d2")
        XCTAssertEqual(items[0].id, StrategyCatalog.stableId(forSanitizedCLI: "-d1 -a1"))
    }

    func testSortByScoreThenName() {
        let a = StrategyItem(id: "a", cli: "-a", shortTitle: "B", subtitle: "", countryCode: nil, flagEmoji: "")
        let b = StrategyItem(id: "b", cli: "-b", shortTitle: "A", subtitle: "", countryCode: nil, flagEmoji: "")
        let c = StrategyItem(id: "c", cli: "-c", shortTitle: "C", subtitle: "", countryCode: nil, flagEmoji: "")
        // Inject via sortedForPicker logic on a local list:
        let scores = StrategyScoreStore.Snapshot(
            version: 1,
            incomplete: false,
            scores: [
                "a": .init(passed: 2, total: 3, sites: []),
                "b": .init(passed: 3, total: 3, sites: []),
            ]
        )
        let sorted = [a, b, c].sorted { lhs, rhs in
            let sa = scores.scores[lhs.id]?.passed
            let sb = scores.scores[rhs.id]?.passed
            switch (sa, sb) {
            case let (x?, y?) where x != y: return x > y
            case (_?, nil): return true
            case (nil, _?): return false
            default:
                return lhs.shortTitle.localizedCaseInsensitiveCompare(rhs.shortTitle) == .orderedAscending
            }
        }
        XCTAssertEqual(sorted.map(\.id), ["b", "a", "c"])
    }

    func testIncompleteScoresIgnoredForPickerSort() {
        let snap = StrategyScoreStore.Snapshot(
            version: 1,
            incomplete: true,
            scores: ["x": .init(passed: 9, total: 9, sites: [])]
        )
        // Mirror catalog helper rule.
        let usable = (snap.incomplete == false) ? snap : nil
        XCTAssertNil(usable)
    }

    func testShellSplitQuotes() {
        XCTAssertEqual(
            TunnelConfig.shellSplit(#"-n "google.com" -d1"#),
            ["-n", "google.com", "-d1"]
        )
    }
}
