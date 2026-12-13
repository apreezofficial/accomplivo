import SwiftUI
import UIKit

/// Adds a "Done" bar above the keyboard on every text field/text view in the app.
enum KeyboardDone {
    private static var installed = false
    static func install() {
        guard !installed else { return }
        installed = true
        for name in [UITextField.textDidBeginEditingNotification, UITextView.textDidBeginEditingNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { note in
                guard let view = note.object as? UIResponder & UITextInputTraits else { return }
                let bar = makeBar()
                if let field = view as? UITextField, field.inputAccessoryView == nil { field.inputAccessoryView = bar; field.reloadInputViews() }
                if let text = view as? UITextView, text.inputAccessoryView == nil { text.inputAccessoryView = bar; text.reloadInputViews() }
            }
        }
    }
    private static func makeBar() -> UIToolbar {
        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        let done = UIBarButtonItem(title: "Done", primaryAction: UIAction { _ in
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        })
        bar.items = [UIBarButtonItem(systemItem: .flexibleSpace), done]
        return bar
    }
}
