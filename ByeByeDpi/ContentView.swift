import SwiftUI

struct ContentView: View {
    @Bindable var appState: AppState
    @State private var section: ByeByeSection? = .home
    @State private var showHowItWorks = false

    var body: some View {
        TabView(selection: $section) {
            ForEach(ByeByeSection.main) { item in
                Tab(item.title, systemImage: item.tabIcon(selected: section == item), value: item) {
                    iosTab(item)
                }
            }
            Tab(value: ByeByeSection.about, role: aboutTabRole) {
                iosTab(.about)
            } label: {
                ByeByeSection.about.aboutTabLabel(selected: section == .about)
            }
        }
        .tint(Color.byeByePrimary)
        .byeByeBottomSheet(isPresented: $showHowItWorks, expandsToLarge: true) {
            HowItWorksSheet(onClose: { showHowItWorks = false })
        }
        .task {
            await appState.bootstrap()
            if FirstRun.consumePendingHowItWorksSheet() {
                showHowItWorks = true
            }
        }
    }

    private var aboutTabRole: TabRole {
        if #available(iOS 27.0, *) { .prominent } else { .search }
    }

    private func iosTab(_ item: ByeByeSection) -> some View {
        let active = section == item
        return Group {
            if item == .settings || item == .about {
                NavigationStack { screen(item, active: active) }
            } else {
                screen(item, active: active)
            }
        }
    }

    @ViewBuilder
    private func screen(_ section: ByeByeSection, active: Bool) -> some View {
        switch section {
        case .home:
            HomeView(appState: appState, isActive: active)
        case .settings:
            SettingsView(appState: appState, isActive: active)
        case .about:
            AboutView(isActive: active)
        }
    }
}
