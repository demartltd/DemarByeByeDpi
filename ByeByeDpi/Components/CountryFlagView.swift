import SwiftUI

struct CountryFlagView: View {
    let code: String?
    let emoji: String
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.byeByePrimary.opacity(0.1))
            if emoji.isEmpty {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: size * 0.4))
                    .foregroundStyle(Color.byeByePrimary)
            } else {
                Text(emoji)
                    .font(.system(size: size * 0.6))
            }
        }
        .frame(width: size, height: size)
    }
}
