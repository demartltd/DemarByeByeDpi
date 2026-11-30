import XCTest
@testable import ByeByeDpi

final class LabHelpersTests: XCTestCase {
    func testCompactPairUsesThousands() {
        XCTAssertEqual(LabLiveActivity.compact(99), "99")
        let hundred = LabLiveActivity.compact(100)
        XCTAssertTrue(hundred == "0.1" || hundred == "0,1", hundred)
        let twoTwo = LabLiveActivity.compact(2210)
        XCTAssertTrue(twoTwo == "2.2" || twoTwo == "2,2", twoTwo)
        let seven = LabLiveActivity.compact(7000)
        XCTAssertEqual(seven, "7")
        let pair = LabLiveActivity.compactPair(done: 2210, total: 7000)
        XCTAssertTrue(pair == "2.2/7" || pair == "2,2/7", pair)
    }

    func testCustomLabItemUsesSanitizedCLI() {
        let previous = TunnelConfig.customCLI
        defer { TunnelConfig.customCLI = previous }
        TunnelConfig.customCLI = "-d1 -S -a1"
        let item = StrategyCatalog.customLabItem()
        XCTAssertEqual(item?.id, TunnelConfig.customId)
        XCTAssertEqual(item?.cli, "-d1 -a1")
        XCTAssertEqual(item?.shortTitle, String(localized: "Custom"))
    }

    func testLabStrategiesAppendsCustom() {
        let previous = TunnelConfig.customCLI
        defer { TunnelConfig.customCLI = previous }
        TunnelConfig.customCLI = "-o1 -a1"
        let lab = StrategyCatalog.labStrategies()
        XCTAssertEqual(lab.last?.id, TunnelConfig.customId)
        XCTAssertGreaterThan(lab.count, StrategyCatalog.all.count)
    }
}
