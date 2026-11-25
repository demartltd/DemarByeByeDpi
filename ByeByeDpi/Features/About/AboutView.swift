import SwiftUI

struct AboutView: View {
    let isActive: Bool

    var body: some View {
        Group {
            if isActive { activeContent } else { Color.clear }
        }
        .background(Color.byeByeSurface.ignoresSafeArea())
    }

    private var activeContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(Color.byeByePrimary)
                Text(String(localized: "About"))
                    .font(.byeByeHeadlineMedium)
                    .foregroundStyle(Color.byeByeOnSurface)
                Text(String(localized: "Local ByeDpi SOCKS proxy with Packet Tunnel DPI bypass."))
                    .font(.byeByeBodyMedium)
                    .foregroundStyle(Color.byeByeOnSurfaceVariant)
                    .multilineTextAlignment(.center)
                Text(String(localized: "License: GNU GPLv3"))
                    .font(.byeByeBodySmall)
                    .foregroundStyle(Color.byeByeOnSurfaceVariant)
                Text(Bundle.main.byeByeVersionLabel)
                    .font(.byeByeBodySmall)
                    .foregroundStyle(Color.byeByeOnSurface.opacity(0.50))
                    .padding(.top, 20)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.top, 64)
            .padding(.bottom, 20)
        }
    }
}
