import SwiftUI

#if os(macOS)
struct LanguageMenuSheet: View {
    let currentCode: String
    let onSelect: (String) -> Void

    var body: some View {
        VStack(spacing: 12) {
            ForEach(AppLanguage.supported, id: \.self) { code in
                Button {
                    onSelect(code)
                } label: {
                    HStack(spacing: 12) {
                        Text(AppLanguage.flag(for: code))
                            .font(.system(size: 22))
                        Text(AppLanguage.displayName(for: code))
                            .font(.byeByeTitleMedium)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.byeByeOnSurface)
                        Spacer(minLength: 0)
                        if code == currentCode {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.byeByePrimary)
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.byeByeOutline.opacity(0.20), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .byeByeSheetChrome(horizontalPadding: 16, bottomPadding: 8)
    }
}

extension View {
    func languageMenu(
        isPresented: Binding<Bool>,
        currentCode: String,
        onSelect: @escaping (String) -> Void
    ) -> some View {
        byeByeBottomSheet(isPresented: isPresented) {
            LanguageMenuSheet(currentCode: currentCode) { code in
                isPresented.wrappedValue = false
                onSelect(code)
            }
        }
    }
}
#endif
