import SwiftUI
import Domain
import DesignSystem

/// Carries the editor's bar up to the screen, which pins it edge to edge
/// above the keyboard (the system keyboard toolbar can't be restyled).
@MainActor
@Observable
final class ScriptBarHost {
    var content: AnyView?
}

/// Full-width translucent glass strip that sits on the keyboard.
struct ScriptKeyboardBarChrome<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.appPalette) private var palette

    var body: some View {
        content()
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background { glass }
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(palette.cardStroke)
                    .frame(height: 0.5)
                    .ignoresSafeArea(edges: .horizontal)
            }
            .transition(.opacity)
    }

    @ViewBuilder
    private var glass: some View {
        if #available(iOS 26.0, *) {
            Rectangle()
                .fill(palette.accent.opacity(0.06))
                .glassEffect(.regular, in: Rectangle())
                .ignoresSafeArea(edges: [.horizontal, .bottom])
        } else {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea(edges: [.horizontal, .bottom])
        }
    }
}

/// The strip above the keyboard: element types, then whatever helps right
/// now: cast names on a Character line, that character's Lines to Land
/// while they speak.
struct ScriptElementBar: View {
    let currentKind: ScriptElementKind?
    let nameSuggestions: [String]
    let lineSuggestions: [String]
    let onKind: (ScriptElementKind) -> Void
    let onName: (String) -> Void
    let onLine: (String) -> Void
    let onDelete: () -> Void
    let onDone: () -> Void

    @Environment(\.appPalette) private var palette

    private static let kinds: [ScriptElementKind] = [
        .action, .character, .dialogue, .parenthetical, .transition, .heading
    ]

    var body: some View {
        HStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    suggestions
                    ForEach(Self.kinds, id: \.self) { kind in
                        kindChip(kind)
                    }
                }
                .padding(.horizontal, 2)
            }
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.textMuted)
                    .frame(width: 32, height: 32)
            }
            .accessibilityLabel(L10n.ScriptCopy.delete)
            Button(L10n.ScriptCopy.done, action: onDone)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.accent)
        }
    }

    @ViewBuilder
    private var suggestions: some View {
        ForEach(nameSuggestions, id: \.self) { name in
            chip(name, icon: "person.fill", tint: palette.accent) { onName(name) }
        }
        ForEach(lineSuggestions, id: \.self) { line in
            chip("“\(line)”", icon: "quote.opening", tint: .pink) { onLine(line) }
        }
        if !nameSuggestions.isEmpty || !lineSuggestions.isEmpty {
            Divider().frame(height: 20)
        }
    }

    private func kindChip(_ kind: ScriptElementKind) -> some View {
        let selected = kind == currentKind
        return Button { onKind(kind) } label: {
            Text(L10n.ScriptCopy.elementName(kind))
                .font(.caption.weight(.semibold))
                .foregroundStyle(selected ? Color.white : palette.textPrimary)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(
                    selected ? AnyShapeStyle(palette.accent) : AnyShapeStyle(palette.cardStroke.opacity(0.4)),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func chip(_ title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .foregroundStyle(tint)
                .padding(.horizontal, 10)
                .frame(maxWidth: 220, minHeight: 30)
                .background(tint.opacity(0.14), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
