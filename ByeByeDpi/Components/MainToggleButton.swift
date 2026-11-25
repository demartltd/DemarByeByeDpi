import NetworkExtension
import SwiftUI

struct MainToggleButton: View {
    let status: NEVPNStatus
    var onTap: (() -> Void)?

    private var isOn: Bool { status == .connected }
    private var busy: Bool {
        status == .connecting || status == .disconnecting || status == .reasserting
    }
    private var compact: Bool { isOn || status == .disconnecting }

    private var fill: Color {
        compact ? .byeByePrimaryContainer : .byeByeSurfaceContainerHighest
    }

    private var iconColor: Color {
        compact ? .byeByeOnPrimaryContainer : .byeByeOnSurfaceVariant
    }

    var body: some View {
        let diameter: CGFloat = compact ? 116 : 200
        let iconSize: CGFloat = compact ? 44 : 92

        VStack(spacing: 0) {
            Button(action: { onTap?() }) {
                Circle()
                    .fill(fill)
                    .frame(width: diameter, height: diameter)
                    .overlay { indicator(iconSize: iconSize) }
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
        .animation(.easeOut(duration: 0.32), value: compact)
        .animation(.easeOut(duration: 0.32), value: isOn)
    }

    @ViewBuilder
    private func indicator(iconSize: CGFloat) -> some View {
        if busy {
            SpinningRefreshIcon(color: iconColor)
        } else if isOn {
            Image(systemName: "shield.fill")
                .font(.system(size: iconSize))
                .foregroundStyle(iconColor)
        } else {
            Image(systemName: "power")
                .font(.system(size: iconSize))
                .foregroundStyle(iconColor)
        }
    }
}

private struct SpinningRefreshIcon: View {
    let color: Color
    private let size: CGFloat = 46
    private let lineWidth: CGFloat = 3.5

    @State private var rotation: Double = 0

    var body: some View {
        Circle()
            .trim(from: 0.1, to: 0.75)
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            .frame(width: size - lineWidth, height: size - lineWidth)
            .rotationEffect(.degrees(rotation))
            .frame(width: size, height: size)
            .onAppear {
                withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                    rotation = 360
                }
            }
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
