import SwiftUI

enum ByeByeSection: CaseIterable, Hashable, Identifiable {
    case home, settings, about

    static let main: [ByeByeSection] = [.home, .settings]

    var id: Self { self }

    var title: String {
        switch self {
        case .home: String(localized: "Home")
        case .settings: String(localized: "Settings")
        case .about: String(localized: "About")
        }
    }

    func tabIcon(selected: Bool) -> String {
        switch self {
        case .home: selected ? "house.fill" : "house"
        case .settings: selected ? "gearshape.fill" : "gearshape"
        case .about: selected ? "info.circle.fill" : "info.circle"
        }
    }

    /// iOS 26+: icon-only (Liquid Glass / prominent). iOS 18: Label with title.
    @ViewBuilder
    func aboutTabLabel(selected: Bool) -> some View {
        if #available(iOS 26.0, *) {
            Image(systemName: tabIcon(selected: selected))
                .accessibilityLabel(title)
        } else {
            Label(title, systemImage: tabIcon(selected: selected))
        }
    }
}
