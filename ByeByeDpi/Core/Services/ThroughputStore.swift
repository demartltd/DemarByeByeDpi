import Foundation

enum ThroughputStore {
    private static let upKey = "throughputUpBps"
    private static let downKey = "throughputDownBps"
    private static let updatedKey = "throughputUpdatedAt"

    private static var defaults: UserDefaults { TunnelConstants.appGroupDefaults }

    static func write(upBps: Int64, downBps: Int64) {
        let d = defaults
        d.set(upBps, forKey: upKey)
        d.set(downBps, forKey: downKey)
        d.set(Date().timeIntervalSince1970, forKey: updatedKey)
    }

    static func clear() {
        let d = defaults
        d.removeObject(forKey: upKey)
        d.removeObject(forKey: downKey)
        d.removeObject(forKey: updatedKey)
    }

    static func read(maxAge: TimeInterval = 3) -> (up: Int64, down: Int64)? {
        let d = defaults
        let updated = d.double(forKey: updatedKey)
        guard updated > 0, Date().timeIntervalSince1970 - updated <= maxAge else { return nil }
        guard let up = d.object(forKey: upKey) as? NSNumber,
              let down = d.object(forKey: downKey) as? NSNumber
        else { return nil }
        return (up.int64Value, down.int64Value)
    }
}
