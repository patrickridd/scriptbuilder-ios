import Foundation
import Domain

extension L10n {
    /// Write tab copy. English only for now (TODO: translate `scene.script.*`).
    enum ScriptCopy {
        static func elementName(_ kind: ScriptElementKind) -> String {
            switch kind {
            case .heading: return L10n.string("scene.script.element.heading", default: "Heading")
            case .action: return L10n.string("scene.script.element.action", default: "Action")
            case .character: return L10n.string("scene.script.element.character", default: "Character")
            case .parenthetical: return L10n.string("scene.script.element.parenthetical", default: "Paren")
            case .dialogue: return L10n.string("scene.script.element.dialogue", default: "Dialogue")
            case .transition: return L10n.string("scene.script.element.transition", default: "Transition")
            }
        }

        static func placeholder(_ kind: ScriptElementKind) -> String {
            switch kind {
            case .heading: return "EXT. ROOFTOP – NIGHT"
            case .action: return L10n.string("scene.script.placeholder.action", default: "What do we see?")
            case .character: return L10n.string("scene.script.placeholder.character", default: "NAME")
            case .parenthetical: return L10n.string("scene.script.placeholder.parenthetical", default: "(beat)")
            case .dialogue: return L10n.string("scene.script.placeholder.dialogue", default: "What do they say?")
            case .transition: return "CUT TO:"
            }
        }

        static var headingUnset: String {
            L10n.string("scene.script.heading.unset", default: "INT. LOCATION – DAY")
        }
        static var headingHint: String {
            L10n.string("scene.script.heading.hint", default: "Tap to set the scene heading")
        }
        static var startWriting: String {
            L10n.string("scene.script.start", default: "Start with what we see")
        }
        static var startHint: String {
            L10n.string("scene.script.start.hint", default: "Return moves to the next element. Tap a type above the keyboard to change it.")
        }
        // Ghosted sample on the inline blank page (`ScriptStartCard`).
        static var sampleActionLabel: String { L10n.string("scene.script.sample.actionLabel", default: "Action") }
        static var sampleCharacterLabel: String { L10n.string("scene.script.sample.characterLabel", default: "Character") }
        static var sampleDialogueLabel: String { L10n.string("scene.script.sample.dialogueLabel", default: "Dialogue") }
        static var sampleAction: String {
            L10n.string("scene.script.sample.action", default: "Rain hammers the rooftop. MARA edges toward the ledge.")
        }
        static var sampleCharacter: String { L10n.string("scene.script.sample.character", default: "MARA") }
        static var sampleDialogue: String {
            L10n.string("scene.script.sample.dialogue", default: "Don’t make me do this.")
        }
        static var expand: String {
            L10n.string("scene.script.expand", default: "Expand script to full screen")
        }
        static var collapse: String {
            L10n.string("scene.script.collapse", default: "Exit full screen")
        }
        static var showPlan: String { L10n.string("scene.script.showPlan", default: "Show your plan") }
        static var startPlaceholder: String {
            L10n.string("scene.script.startPlaceholder", default: "Start with what we see…")
        }
        static var cribTitle: String { L10n.string("scene.script.crib.title", default: "Your Plan") }
        static var cribEdit: String { L10n.string("scene.script.crib.edit", default: "Edit in Plan") }
        static var cribEmpty: String {
            L10n.string("scene.script.crib.empty", default: "Nothing planned yet. Shape the scene on the Plan tab first, or just start writing.")
        }
        static var descriptionLabel: String { L10n.string("scene.script.crib.description", default: "Description") }
        static var turnLabel: String { L10n.string("scene.script.crib.turn", default: "The Turn") }
        static var momentsLabel: String { L10n.string("scene.script.crib.moments", default: "Key Moments") }
        static var castLabel: String { L10n.string("scene.script.bar.cast", default: "Cast") }
        static var linesLabel: String { L10n.string("scene.script.bar.lines", default: "Lines to Land") }
        static var delete: String { L10n.string("scene.script.bar.delete", default: "Delete element") }
        static var done: String { L10n.string("scene.script.bar.done", default: "Done") }

        static func addToCast(_ name: String) -> String {
            String(format: L10n.string("scene.script.cast.add", default: "Add %@ to this scene’s cast?"), name)
        }
        static var addAction: String { L10n.string("scene.script.cast.addAction", default: "Add") }
        /// "MARA" or "MARA and DEV" — names put in caps on first appearance.
        static func introduced(_ names: [String]) -> String {
            let list = ListFormatter.localizedString(byJoining: names)
            return String(
                format: L10n.string("scene.script.intro.capitalized", default: "Capitalized %@ — first time on screen"),
                list
            )
        }
        static var undo: String { L10n.string("scene.script.intro.undo", default: "Undo") }
        static var undoHint: String {
            L10n.string("scene.script.intro.undoHint", default: "Puts the name back the way you typed it")
        }
        static func notInCharacters(_ name: String) -> String {
            String(format: L10n.string("scene.script.cast.unknown", default: "%@ isn’t in your Characters yet."), name)
        }
        static var newLocation: String {
            L10n.string("scene.script.heading.mid", default: "New location — this could be its own scene")
        }

        static func pageEstimate(eighths: Int) -> String {
            let pages = eighths / 8
            let rest = eighths % 8
            let text: String
            switch (pages, rest) {
            case (0, _): text = "\(max(rest, 1))/8"
            case (_, 0): text = "\(pages)"
            default: text = "\(pages) \(rest)/8"
            }
            return String(format: L10n.string("scene.script.pages", default: "≈ %@ pg"), text)
        }

        /// One page ≈ one minute on screen, so an eighth ≈ 7.5 seconds.
        static func screenTime(eighths: Int) -> String {
            let seconds = Int((Double(eighths) * 7.5).rounded())
            let minutes = seconds / 60
            let rest = seconds % 60
            if minutes == 0 {
                return String(format: L10n.string("scene.script.time.seconds", default: "≈ %d sec of screen time"), seconds)
            }
            if rest == 0 {
                return String(format: L10n.string("scene.script.time.minutes", default: "≈ %d min of screen time"), minutes)
            }
            return String(
                format: L10n.string("scene.script.time.minutesSeconds", default: "≈ %d min %d sec of screen time"),
                minutes, rest
            )
        }

        static var footerHint: String {
            L10n.string("scene.script.footer.hint", default: "Switches between page count and screen time")
        }
    }
}
