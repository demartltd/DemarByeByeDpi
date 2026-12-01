import XCTest
@testable import ByeByeDpi

final class LegalDocumentsTests: XCTestCase {
    func testDocumentURLs() {
        XCTAssertEqual(
            LegalDocument.terms.url.absoluteString,
            "https://raw.githubusercontent.com/demartltd/tos-pp/refs/heads/main/ToS.md"
        )
        XCTAssertEqual(
            LegalDocument.privacy.url.absoluteString,
            "https://raw.githubusercontent.com/demartltd/tos-pp/refs/heads/main/pp.md"
        )
    }

    func testSocialAndGitHubLinks() {
        let urls = FontAwesomeBrands.links.map(\.url.absoluteString)
        XCTAssertEqual(urls.count, 4)
        XCTAssertEqual(urls[0], "https://x.com/DemarLtd")
        XCTAssertFalse(urls.contains { $0.contains("t.me") })
        XCTAssertEqual(urls[3], "https://github.com/demartltd/DemarByeByeDpi")
    }

    func testFirstInstallPinsRU1() {
        let d = TunnelConstants.appGroupDefaults
        let strategyKey = "strategyId"
        let legacyKey = "strategyPreset"
        let cachedKey = "cachedStrategyCLI"
        let pendingKey = "pendingHowItWorksSheet"
        let prevStrategy = d.object(forKey: strategyKey)
        let prevLegacy = d.object(forKey: legacyKey)
        let prevCached = d.object(forKey: cachedKey)
        let prevPending = UserDefaults.standard.object(forKey: pendingKey)
        defer {
            if let prevStrategy { d.set(prevStrategy, forKey: strategyKey) } else { d.removeObject(forKey: strategyKey) }
            if let prevLegacy { d.set(prevLegacy, forKey: legacyKey) } else { d.removeObject(forKey: legacyKey) }
            if let prevCached { d.set(prevCached, forKey: cachedKey) } else { d.removeObject(forKey: cachedKey) }
            if let prevPending { UserDefaults.standard.set(prevPending, forKey: pendingKey) }
            else { UserDefaults.standard.removeObject(forKey: pendingKey) }
        }
        d.removeObject(forKey: strategyKey)
        d.removeObject(forKey: legacyKey)
        d.removeObject(forKey: cachedKey)
        UserDefaults.standard.removeObject(forKey: pendingKey)

        FirstRun.applyIfNeeded()
        XCTAssertEqual(StrategyCatalog.item(id: TunnelConfig.strategyId)?.shortTitle, "RU-1")
        XCTAssertTrue(FirstRun.consumePendingHowItWorksSheet())
        XCTAssertFalse(FirstRun.consumePendingHowItWorksSheet())

        FirstRun.applyIfNeeded()
        XCTAssertFalse(FirstRun.consumePendingHowItWorksSheet())
    }

    func testDecodeAcceptsUTF8Body() throws {
        let data = Data("# Terms\n\nHello".utf8)
        let response = HTTPURLResponse(
            url: LegalDocument.terms.url,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        XCTAssertEqual(try LegalDocumentLoader.decode(data: data, response: response), "# Terms\n\nHello")
    }

    func testDecodeRejectsNon200() {
        let response = HTTPURLResponse(
            url: LegalDocument.privacy.url,
            statusCode: 404,
            httpVersion: nil,
            headerFields: nil
        )!
        XCTAssertThrowsError(try LegalDocumentLoader.decode(data: Data("# x".utf8), response: response)) { error in
            XCTAssertEqual(error as? LegalDocumentError, .badStatus(404))
        }
    }

    func testDecodeRejectsEmpty() {
        let response = HTTPURLResponse(
            url: LegalDocument.terms.url,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        XCTAssertThrowsError(try LegalDocumentLoader.decode(data: Data("   \n".utf8), response: response)) { error in
            XCTAssertEqual(error as? LegalDocumentError, .emptyOrInvalid)
        }
    }
}
