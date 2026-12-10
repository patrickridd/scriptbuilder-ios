import SwiftUI
import Domain
import DesignSystem

/// The scene's plan, folded above the page so the writer can glance at it.
/// Read-only: writing never rewrites the plan; "Edit in Plan" jumps there.
struct ScriptCribSheet: View {
    let scene: Domain.Scene
    let onOpenPlan: () -> Void

    @State private var isOpen = true
    @Environment(\.appPalette) private var palette

    private var entries: [(label: String, text: String)] {
        let turn = [scene.turnFrom, scene.turnTo]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let turnText = turn.allSatisfy(\.isEmpty) ? "" : "\(turn[0]) → \(turn[1])"
        let all: [(String, String)] = [
            (L10n.ScriptCopy.descriptionLabel, scene.sceneDescription),
            (L10n.ScriptCopy.turnLabel, turnText),
            (L10n.ScriptCopy.momentsLabel, scene.action)
        ]
        return all
            .map { (label: $0.0, text: $0.1.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .filter { !$0.text.isEmpty }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            header
            if isOpen {
                Rectangle().fill(palette.cardStroke.opacity(0.7)).frame(height: 1)
                details
                    .padding(.horizontal, 14)
                    .padding(.vertical, 16)
                    .transition(.opacity)
            }
        }
        .background(palette.cardSurface)
        .clipShape(shape)
        .overlay(shape.stroke(palette.cardStroke, lineWidth: 1))
    }

    private var header: some View {
        Button {
            withAnimation(.smooth(duration: 0.3)) { isOpen.toggle() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "list.bullet.clipboard.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.accent)
                Text(L10n.ScriptCopy.cribTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textMuted)
                    .rotationEffect(.degrees(isOpen ? 0 : -90))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(FieldHeaderBackground())
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOpen ? Text("Expanded") : Text("Collapsed"))
    }

    @ViewBuilder
    private var details: some View {
        let items = entries
        VStack(alignment: .leading, spacing: 14) {
            if items.isEmpty {
                Text(L10n.ScriptCopy.cribEmpty)
                    .font(.footnote)
                    .foregroundStyle(palette.textMuted)
            }
            ForEach(Array(items.enumerated()), id: \.element.label) { index, entry in
                if index > 0 { hairline }
                entryView(label: entry.label, text: entry.text)
            }
            editButton
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var hairline: some View {
        Rectangle()
            .fill(palette.cardStroke.opacity(0.6))
            .frame(height: 1)
    }

    /// The only accent element in the card, shaped like a button, so blue
    /// always means "tap me" here.
    private var editButton: some View {
        Button(action: onOpenPlan) {
            Label(L10n.ScriptCopy.cribEdit, systemImage: "pencil")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.accent)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(palette.accent.opacity(0.12)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    /// Neutral bold label over primary text: weight and caps set the label
    /// apart without colour, so it never reads as tappable.
    private func entryView(label: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(.caption2.weight(.heavy))
                .tracking(0.9)
                .foregroundStyle(palette.textMuted)
            Text(text)
                .font(.footnote)
                .foregroundStyle(palette.textPrimary)
                .lineSpacing(2)
                .lineLimit(4)
        }
        .accessibilityElement(children: .combine)
    }
}
