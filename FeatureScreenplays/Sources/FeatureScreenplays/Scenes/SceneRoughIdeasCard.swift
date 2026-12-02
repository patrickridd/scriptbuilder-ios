import SwiftUI
import Domain
import DesignSystem

/// Page-level title for a Plan-tab section ("Big Picture", "Close-Up").
/// Both sections use this one view so they always read as equals.
struct ScenePlanSectionTitle: View {
    @Environment(\.appPalette) private var palette
    let title: String

    var body: some View {
        Text(title)
            .font(.title3.weight(.semibold))
            .foregroundStyle(palette.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 4)
    }
}

/// Plan-tab "Close-Up" section: key moments and lines the writer wants to land.
/// Backed by the scene's `action` / `dialogue` fields, so nothing moves in storage.
struct SceneRoughIdeasCard: View {
    @Binding var scene: Domain.Scene
    @Binding var focusRequest: AnyHashable?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScenePlanSectionTitle(title: L10n.SceneWrite.closeUpTitle)
            VStack(spacing: 16) {
                ideaField(.action, text: $scene.action)
                ideaField(.dialogue, text: $scene.dialogue)
            }
        }
    }

    /// Each idea is a standard `ExpandableTextField`, so title, subtitle and
    /// body line up with Description and Notes.
    private func ideaField(_ field: SceneField, text: Binding<String>) -> some View {
        ExpandableTextField(
            title: field.title,
            prompt: field.prompt,
            placeholder: L10n.SceneCraft.placeholder(field),
            placeholderHint: L10n.SceneCraft.placeholderHint(field),
            systemImage: field.systemImage,
            focusRequest: $focusRequest,
            focusID: AnyHashable(field),
            text: text
        )
        .id(field)
    }
}

/// The Write tab until the screenplay editor ships: a quiet page that opens
/// on the scene's slugline, plus a pointer to any rough ideas on Plan.
struct SceneWritePlaceholder: View {
    @Environment(\.appPalette) private var palette
    let heading: SceneHeading
    let roughIdeaCount: Int
    let onOpenPlan: () -> Void

    private var slugline: String {
        SceneField.isHeadingSet(heading) ? heading.formatted : L10n.SceneCraft.headingPreviewEmpty
    }

    var body: some View {
        VStack(spacing: 14) {
            page
            if roughIdeaCount > 0 { ideasButton }
        }
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(slugline)
                .font(.system(.subheadline, design: .monospaced).weight(.bold))
                .foregroundStyle(palette.textPrimary)
                .textCase(.uppercase)
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.SceneWrite.placeholderTitle)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Text(L10n.SceneWrite.placeholderBody)
                    .font(.subheadline)
                    .foregroundStyle(palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            caretLine
        }
        .frame(maxWidth: .infinity, minHeight: 240, alignment: .topLeading)
        .sceneCardSurface()
        .accessibilityElement(children: .combine)
    }

    /// A blinking-cursor hint that this is where the script will go.
    private var caretLine: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(palette.accent)
            .frame(width: 2, height: 22)
            .phaseAnimator([1.0, 0.15]) { content, opacity in
                content.opacity(opacity)
            } animation: { _ in .easeInOut(duration: 0.7) }
            .accessibilityHidden(true)
    }

    private var ideasButton: some View {
        Button {
            Haptics.selection()
            onOpenPlan()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(palette.accent)
                Text(L10n.SceneWrite.ideasWaiting(roughIdeaCount))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.textMuted)
            }
            .padding(14)
            .background(palette.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

extension L10n {
    /// Copy for the Plan section titles and the Write tab placeholder (English first).
    enum SceneWrite {
        static var bigPictureTitle: String { L10n.string("scene.plan.bigPicture.title", default: "Big Picture") }
        static var closeUpTitle: String { L10n.string("scene.plan.closeUp.title", default: "Close-Up") }
        static var placeholderTitle: String { L10n.string("scene.write.placeholder.title", default: "Your script starts here") }
        static var placeholderBody: String {
            L10n.string("scene.write.placeholder.body", default: "Soon you'll write this scene in proper screenplay format, right on this page.")
        }
        static func ideasWaiting(_ count: Int) -> String {
            count == 1
                ? L10n.string("scene.write.ideas.one", default: "1 Close-Up idea waiting on Plan")
                : L10n.format("scene.write.ideas.other", default: "%d Close-Up ideas waiting on Plan", count)
        }
    }
}
