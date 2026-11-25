import SwiftUI

/// Large circular power toggle — visual shell (no connection logic yet).
struct MainToggleButton: View {
    var isOn: Bool = false
    var onTap: (() -> Void)?

    private var fill: Color {
        isOn ? .byeByePrimaryContainer : .byeByeSurfaceContainerHighest
    }

    private var iconColor: Color {
        isOn ? .byeByeOnPrimaryContainer : .byeByeOnSurfaceVariant
    }

    var body: some View {
        let diameter: CGFloat = isOn ? 116 : 200
        let iconSize: CGFloat = isOn ? 44 : 92

        VStack(spacing: 0) {
            Button(action: { onTap?() }) {
                Circle()
                    .fill(fill)
                    .frame(width: diameter, height: diameter)
                    .overlay {
                        Image(systemName: isOn ? "shield.fill" : "power")
                            .font(.system(size: iconSize))
                            .foregroundStyle(iconColor)
                    }
            }
            .buttonStyle(MainCircleButtonStyle())
            .disabled(onTap == nil)

            if isOn {
                Text(String(localized: "Connected"))
                    .font(.byeByeTitleMedium)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.byeByePrimary)
                    .padding(.top, 14)
            }
        }
        .animation(.easeOut(duration: 0.32), value: isOn)
    }
}

private struct MainCircleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                if configuration.isPressed {
                    Circle().fill(Color.byeByePrimary.opacity(0.10))
                }
            }
    }
}
