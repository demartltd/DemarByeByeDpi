import XCTest
@testable import ByeByeDpi

final class StrategyCatalogTests: XCTestCase {
    func testStableIdIsDeterministic() {
        let a = StrategyCatalog.stableId(forSanitizedCLI: "-d1 -a1")
        let b = StrategyCatalog.stableId(forSanitizedCLI: "-d1 -a1")
        let c = StrategyCatalog.stableId(forSanitizedCLI: "-d1 -a2")
        XCTAssertEqual(a, b)
        XCTAssertEqual(a.count, 16)
        XCTAssertNotEqual(a, c)
    }

    func testEmptyAfterSanitizeDropped() {
        let items = StrategyCatalog.parseStrategies("-S -Y -f 1\n-d1")
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].cli, "-d1")
    }
}
