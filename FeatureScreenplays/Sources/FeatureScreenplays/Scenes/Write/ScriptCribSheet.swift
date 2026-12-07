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
                    .padding(14)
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
        VStack(alignment: .leading, spacing: 10) {
            if entries.isEmpty {
                Text(L10n.ScriptCopy.cribEmpty)
                    .font(.footnote)
                    .foregroundStyle(palette.textMuted)
            }
            ForEach(entries, id: \.label) { entry in
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.label.uppercased())
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.textMuted)
                    Text(entry.text)
                        .font(.footnote)
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(4)
                }
            }
            Button(L10n.ScriptCopy.cribEdit, action: onOpenPlan)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
