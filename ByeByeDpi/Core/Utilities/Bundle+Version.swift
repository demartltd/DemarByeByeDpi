import Foundation

extension Bundle {
    var byeByeVersionLabel: String {
        let marketing = infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "ByeByeDpi - \(marketing) (\(build))"
    }
}
