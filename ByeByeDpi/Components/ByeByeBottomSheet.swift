import SwiftUI

extension View {
    /// iOS: system sheet. macOS: bottom overlay (tap outside / Esc dismisses).
    func byeByeBottomSheet<Content: View>(
        isPresented: Binding<Bool>,
        expandsToLarge: Bool = false,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        #if os(iOS)
        sheet(isPresented: isPresented, onDismiss: { onDismiss?() }, content: content)
        #else
        modifier(
            ByeByeBottomSheetMacOverlay(
                isPresented: isPresented,
                expandsToLarge: expandsToLarge,
                onDismiss: onDismiss,
                sheet: content
            )
        )
        #endif
    }

    func byeByeSheetChrome(
        horizontalPadding: CGFloat = 24,
        bottomPadding: CGFloat = 8,
        showsHandle: Bool = true,
        systemDragIndicator: Bool = false
    ) -> some View {
        modifier(
            ByeByeSheetChromeModifier(
                horizontalPadding: horizontalPadding,
                bottomPadding: bottomPadding,
                showsHandle: showsHandle,
                systemDragIndicator: systemDragIndicator
            )
        )
    }

    func byeByeSheetPresentation(
        _ detents: Set<PresentationDetent>,
        systemDragIndicator: Bool = false
    ) -> some View {
        #if os(iOS)
        presentationDetents(detents)
            .presentationDragIndicator(systemDragIndicator ? .visible : .hidden)
            .presentationBackground(Color.byeByeSurface)
        #else
        self
        #endif
    }
}

private struct ByeByeSheetChromeModifier: ViewModifier {
    var horizontalPadding: CGFloat
    var bottomPadding: CGFloat
    var showsHandle: Bool
    var systemDragIndicator: Bool
    #if os(iOS)
    @State private var height: CGFloat = 160
    #endif

    func body(content: Content) -> some View {
        let chrome = VStack(spacing: 0) {
            #if os(iOS)
            if showsHandle {
                Capsule()
                    .fill(Color.byeByeOnSurfaceVariant.opacity(0.4))
                    .frame(width: 32, height: 4)
                    .padding(.top, 16)
                    .padding(.bottom, 12)
            }
            #endif
            content
        }
        .padding(.horizontal, horizontalPadding)
        #if os(macOS)
        .padding(.vertical, 16)
        #else
        .padding(.bottom, bottomPadding)
        #endif
        .frame(maxWidth: .infinity, alignment: .top)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.byeByeSurface)

        #if os(iOS)
        chrome
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { _, h in
                guard h > 1, abs(h - height) > 0.5 else { return }
                height = h
            }
            .byeByeSheetPresentation([.height(height)], systemDragIndicator: systemDragIndicator)
        #else
        chrome
        #endif
    }
}

#if os(macOS)
private struct ByeByeBottomSheetMacOverlay<Sheet: View>: ViewModifier {
    @Binding var isPresented: Bool
    var expandsToLarge: Bool
    var onDismiss: (() -> Void)?
    @ViewBuilder var sheet: () -> Sheet
    @FocusState private var overlayFocused: Bool

    func body(content: Content) -> some View {
        content.overlay {
            if isPresented {
                GeometryReader { geo in
                    ZStack(alignment: .bottom) {
                        Color.black.opacity(0.55)
                            .ignoresSafeArea()
                            .contentShape(Rectangle())
                            .onTapGesture { isPresented = false }
                        sheet()
                            .frame(
                                maxWidth: .infinity,
                                maxHeight: expandsToLarge ? geo.size.height * 0.92 : nil,
                                alignment: .top
                            )
                            .fixedSize(horizontal: false, vertical: !expandsToLarge)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .black.opacity(0.18), radius: 16, y: 4)
                            .padding(16)
                    }
                }
                .focusable()
                .focusEffectDisabled()
                .focused($overlayFocused)
                .onKeyPress(.escape) {
                    isPresented = false
                    return .handled
                }
                .onExitCommand { isPresented = false }
                .onAppear { overlayFocused = true }
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.18), value: isPresented)
        .onChange(of: isPresented) { _, shown in
            if shown {
                overlayFocused = true
            } else {
                onDismiss?()
            }
        }
    }
}
#endif
