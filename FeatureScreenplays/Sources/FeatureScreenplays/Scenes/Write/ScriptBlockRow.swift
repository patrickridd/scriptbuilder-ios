import SwiftUI
import UIKit
import Domain
import DesignSystem

/// Screenplay type: Courier Prime when it's bundled, otherwise the system's
/// Courier New (same metrics, so page estimates stay honest).
enum ScriptFont {
    static let size: CGFloat = 15

    static var font: Font {
        if UIFont(name: "CourierPrime-Regular", size: size) != nil {
            return .custom("CourierPrime-Regular", size: size, relativeTo: .body)
        }
        return .custom("Courier New", size: size, relativeTo: .body)
    }
}

/// Industry margins as fractions of the page's text width.
struct ScriptIndent {
    let leading: CGFloat
    let trailing: CGFloat
    let alignment: TextAlignment

    init(_ kind: ScriptElementKind) {
        switch kind {
        case .heading, .action: (leading, trailing, alignment) = (0, 0, .leading)
        case .character: (leading, trailing, alignment) = (0.36, 0, .leading)
        case .parenthetical: (leading, trailing, alignment) = (0.26, 0.22, .leading)
        case .dialogue: (leading, trailing, alignment) = (0.16, 0.14, .leading)
        case .transition: (leading, trailing, alignment) = (0.4, 0, .trailing)
        }
    }

    var frameAlignment: Alignment { alignment == .trailing ? .trailing : .leading }
}

/// One editable element on the page. Return is caught as a typed newline
/// and handed to `onReturn` so the editor can open the next element.
struct ScriptBlockRow: View {
    @Binding var element: ScriptElement
    let pageWidth: CGFloat
    let isFocused: Bool
    /// The app rewrote this line while the keyboard was up; the live field
    /// can draw blank then, so plain text stands in until it's tapped.
    var showsStaticText = false
    var onTapStatic: () -> Void = {}
    let onReturn: (_ before: String, _ after: String) -> Void

    @Environment(\.appPalette) private var palette

    var body: some View {
        let standIn = showsStaticText && !isFocused
        ZStack(alignment: .topLeading) {
            field.opacity(standIn ? 0 : 1)
            if standIn { staticText }
        }
    }

    private var staticText: some View {
        let indent = ScriptIndent(element.kind)
        return Text(element.text)
            .font(ScriptFont.font)
            .foregroundStyle(palette.textPrimary)
            .multilineTextAlignment(indent.alignment)
            .padding(.leading, pageWidth * indent.leading)
            .padding(.trailing, pageWidth * indent.trailing)
            .frame(maxWidth: .infinity, alignment: indent.frameAlignment)
            .padding(.vertical, 2)
            .contentShape(Rectangle())
            .onTapGesture(perform: onTapStatic)
    }

    private var field: some View {
        let indent = ScriptIndent(element.kind)
        return TextField(
            "",
            text: textBinding,
            prompt: Text(L10n.ScriptCopy.placeholder(element.kind)).foregroundStyle(palette.textMuted.opacity(0.6)),
            axis: .vertical
        )
        .font(ScriptFont.font)
        .fontWeight(element.kind == .heading ? .bold : .regular)
        .foregroundStyle(palette.textPrimary)
        .multilineTextAlignment(indent.alignment)
        .textInputAutocapitalization(element.kind.isUppercased ? .characters : .sentences)
        .autocorrectionDisabled(element.kind == .character || element.kind == .heading)
        .padding(.leading, pageWidth * indent.leading)
        .padding(.trailing, pageWidth * indent.trailing)
        .frame(maxWidth: .infinity, alignment: indent.frameAlignment)
        .padding(.vertical, 2)
        .background(focusMarker)
        .accessibilityLabel(L10n.ScriptCopy.elementName(element.kind))
    }

    private var focusMarker: some View {
        HStack {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(palette.accent.opacity(isFocused ? 0.7 : 0))
                .frame(width: 3)
                .offset(x: -12)
            Spacer()
        }
    }

    private var textBinding: Binding<String> {
        Binding(
            get: { element.text },
            set: { newValue in
                if let breakIndex = newValue.firstIndex(of: "\n") {
                    let before = String(newValue[..<breakIndex])
                    let after = String(newValue[newValue.index(after: breakIndex)...])
                        .replacingOccurrences(of: "\n", with: " ")
                    onReturn(before, after)
                } else {
                    element.text = element.kind.isUppercased ? newValue.uppercased() : newValue
                }
            }
        )
    }
}
