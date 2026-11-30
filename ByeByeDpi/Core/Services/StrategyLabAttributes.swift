import ActivityKit
import Foundation

struct StrategyLabAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var checksDone: Int
        var checksPassed: Int
        var checksTotal: Int
        var strategyIndex: Int
        var strategyTotal: Int
    }

    var title: String
}
