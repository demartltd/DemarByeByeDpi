import SwiftUI
#if os(iOS)
import UIKit

/// UITextView where Return dismisses the keyboard (SwiftUI FocusState often fails).
struct DismissibleCLIField: UIViewRepresentable {
    @Binding var text: String
    var minHeight: CGFloat = 88

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.delegate = context.coordinator
        tv.backgroundColor = .clear
        tv.textColor = UIColor(Color.byeByeOnSurface)
        tv.tintColor = UIColor(Color.byeByePrimary)
        tv.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        tv.autocapitalizationType = .none
        tv.autocorrectionType = .no
        tv.spellCheckingType = .no
        tv.smartDashesType = .no
        tv.smartQuotesType = .no
        tv.returnKeyType = .done
        tv.textContainerInset = UIEdgeInsets(top: 8, left: 4, bottom: 8, right: 4)
        tv.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        tv.text = text
        context.coordinator.textView = tv
        return tv
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        let width = proposal.width ?? uiView.bounds.width
        let fitting = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: width, height: max(minHeight, min(fitting.height, 160)))
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: DismissibleCLIField
        weak var textView: UITextView?

        init(_ parent: DismissibleCLIField) { self.parent = parent }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text ?? ""
        }

        func textView(
            _ textView: UITextView,
            shouldChangeTextIn range: NSRange,
            replacementText text: String
        ) -> Bool {
            if text == "\n" {
                textView.resignFirstResponder()
                return false
            }
            return true
        }
    }
}
#else
struct DismissibleCLIField: View {
    @Binding var text: String
    var minHeight: CGFloat = 88

    var body: some View {
        TextField(String(localized: "Command-line arguments"), text: $text, axis: .vertical)
            .lineLimit(3...8)
            .frame(minHeight: minHeight)
    }
}
#endif
