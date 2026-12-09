import AppKit
import SwiftUI

struct SearchField: NSViewRepresentable {
    @Binding var text: String
    var onMoveUp: () -> Void
    var onMoveDown: () -> Void
    var onSubmit: () -> Void
    var onEscape: () -> Void

    func makeNSView(context: Context) -> PleaseSearchTextField {
        let field = PleaseSearchTextField()
        field.delegate = context.coordinator
        field.placeholderString = "Search applications..."
        field.font = NSFont.systemFont(ofSize: 20)
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.textColor = .white
        field.cell?.sendsActionOnEndEditing = false

        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.panelDidAppear),
            name: .searchPanelDidAppear,
            object: nil
        )

        return field
    }

    func updateNSView(_ nsView: PleaseSearchTextField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: SearchField

        init(_ parent: SearchField) {
            self.parent = parent
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            parent.text = field.stringValue
        }

        /// Called by the field editor for command selectors (arrows, Return, Escape, etc.)
        /// Return true = we handled it; false = let the field editor handle it normally.
        func control(
            _ control: NSControl,
            textView: NSTextView,
            doCommandBy commandSelector: Selector
        ) -> Bool {
            switch commandSelector {
            case #selector(NSResponder.moveUp(_:)):
                parent.onMoveUp()
                return true
            case #selector(NSResponder.moveDown(_:)):
                parent.onMoveDown()
                return true
            case #selector(NSResponder.insertNewline(_:)):
                parent.onSubmit()
                return true
            case #selector(NSResponder.cancelOperation(_:)):
                parent.onEscape()
                return true
            default:
                // Everything else (selectAll:, cut:, copy:, paste:,
                // moveLeft:, moveRight:, deleteBackward:, etc.)
                // passes through to the field editor.
                return false
            }
        }

        @objc func panelDidAppear() {
            DispatchQueue.main.async { [weak self] in
                guard let coordinator = self else { return }
                if let window = NSApp.keyWindow {
                    window.makeFirstResponder(
                        coordinator.findSearchField(in: window.contentView)
                    )
                }
            }
        }

        private func findSearchField(in view: NSView?) -> PleaseSearchTextField? {
            guard let view else { return nil }
            if let field = view as? PleaseSearchTextField {
                return field
            }
            for subview in view.subviews {
                if let found = findSearchField(in: subview) {
                    return found
                }
            }
            return nil
        }
    }
}

class PleaseSearchTextField: NSTextField {
    override func becomeFirstResponder() -> Bool {
        let didBecome = super.becomeFirstResponder()
        if didBecome, let editor = currentEditor() as? NSTextView {
            Self.disableTextChecking(on: editor)
        }
        return didBecome
    }

    /// Autocorrect must stay off in the search field. When a correction bubble
    /// (NSCorrectionPanel) is showing, AppKit runs a nested event loop that
    /// intercepts events. If the panel is hidden while the bubble is up, the
    /// bubble is orphaned and the app stays in that loop indefinitely, so the
    /// global hotkey stops working until Please is relaunched.
    private static func disableTextChecking(on editor: NSTextView) {
        editor.isAutomaticSpellingCorrectionEnabled = false
        editor.isContinuousSpellCheckingEnabled = false
        editor.isGrammarCheckingEnabled = false
        editor.isAutomaticTextReplacementEnabled = false
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.isAutomaticTextCompletionEnabled = false
    }
}
