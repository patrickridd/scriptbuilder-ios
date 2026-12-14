import SwiftUI
import Domain
import DesignSystem

/// The Write tab: the scene as screenplay pages. The heading on top *is* the
/// Plan tab's heading (one stored value); everything under it is saved to
/// `Scene.script` as Fountain.
struct SceneScriptEditor: View {
    @Binding var scene: Domain.Scene
    let heading: SceneHeading
    let cast: [Character]
    let barHost: ScriptBarHost
    let onEditHeading: () -> Void
    let onOpenPlan: () -> Void
    let onCast: (Character) -> Void
    /// True when this editor is the full-screen copy (button collapses).
    var isFullScreen = false
    /// Expand / collapse; nil hides the button.
    var onToggleFullScreen: (() -> Void)?
    /// Scripts of the scenes before this one, for first-appearance caps.
    var earlierScripts: [String] = []

    @State private var elements: [ScriptElement] = []
    @State private var introductionNote: IntroductionNote?
    /// People the writer un-capped this session; never re-capped.
    @State private var declinedIntroductions: Set<String> = []
    /// Bumped when a line's text is rewritten from outside the field, so its
    /// text view is rebuilt (an edited multi-line field kept its scroll on the
    /// blank line after Return and looked empty).
    @State private var rowRevisions: [UUID: Int] = [:]
    /// Lines rewritten by the app; drawn as plain text until tapped.
    @State private var staticRows: Set<UUID> = []
    @State private var pageWidth: CGFloat = 300
    @AppStorage("script.footer.showsScreenTime") private var showsScreenTime = false
    @FocusState private var focusedID: UUID?
    @Environment(\.appPalette) private var palette

    var body: some View {
        // The plan card lives only behind full screen's clipboard button —
        // inline, the Plan tab is one tap away (user's call).
        page
        .animation(.smooth(duration: 0.25), value: scene.hasScript)
        .onAppear { elements = Fountain.parse(scene.script) }
        .onChange(of: elements) { _, newValue in
            let text = Fountain.serialize(newValue)
            if text != scene.script { scene.script = text }
        }
        // The other copy (inline or full screen) may have edited the script.
        .onChange(of: scene.script) { _, newValue in
            if newValue != Fountain.serialize(elements) { elements = Fountain.parse(newValue) }
        }
        .onChange(of: focusedID) { oldValue, newValue in
            if let newValue { staticRows.remove(newValue) }
            dropIfEmpty(oldValue)
            introduceNames(in: oldValue)
        }
        .onChange(of: barRevision, initial: true) { _, _ in publishBar() }
        .onDisappear { barHost.content = nil }
    }

    /// Everything the bar draws; when it changes the bar is rebuilt.
    private var barRevision: [String] {
        guard let index = focusedIndex else { return [] }
        let current = elements[index]
        let names = current.kind == .character ? nameSuggestions(for: current.text) : []
        return [current.id.uuidString, current.kind.rawValue] + names + lineSuggestions()
    }

    private func publishBar() {
        withAnimation(.smooth(duration: 0.2)) {
            barHost.content = focusedID == nil ? nil : AnyView(elementBar)
        }
    }

    // MARK: - Page

    private var page: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Expand rides the heading's trailing side, on the page it opens.
            headingRow
            ForEach($elements) { $element in
                VStack(alignment: .leading, spacing: 6) {
                    ScriptBlockRow(
                        element: $element,
                        pageWidth: pageWidth,
                        isFocused: focusedID == element.id,
                        showsStaticText: staticRows.contains(element.id),
                        onTapStatic: { focusedID = element.id },
                        onReturn: { before, after in
                            handleReturn(on: element.id, before: before, after: after)
                        }
                    )
                    .id(rowRevisions[element.id, default: 0])
                    .focused($focusedID, equals: element.id)
                    notice(for: element)
                }
                .padding(.top, topGap(before: element))
            }
            if elements.isEmpty {
                if isFullScreen { blankPagePrompt } else { startButton }
            }
            // Inline, the card stretches to the screen bottom; the footer rides it.
            Spacer(minLength: 0)
            pageFooter
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onGeometryChange(for: CGFloat.self) { proxy in proxy.size.width - 44 } action: { width in
            pageWidth = max(width, 200)
        }
        .modifier(ScriptPageCard(isCard: !isFullScreen))
    }

    /// Full screen's blank page: faint text where the first line will go.
    private var blankPagePrompt: some View {
        Button {
            insert(ScriptElement(kind: .action), at: 0)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.ScriptCopy.startPlaceholder)
                    .font(ScriptFont.font)
                    .foregroundStyle(palette.textMuted.opacity(0.7))
                Text(L10n.ScriptCopy.startHint)
                    .font(.caption)
                    .foregroundStyle(palette.textMuted.opacity(0.6))
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 240, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.ScriptCopy.startWriting)
    }

    /// Inline: the heading with the expand button in the page's top-right
    /// corner (user's call), so it's clear the page is what grows.
    /// Full screen closes from its toolbar, so the heading runs alone.
    private var headingRow: some View {
        HStack(alignment: .top, spacing: 10) {
            headingLine
            if !isFullScreen, let onToggleFullScreen {
                ScriptRoundButton(
                    systemImage: "arrow.up.left.and.arrow.down.right",
                    label: L10n.ScriptCopy.expand
                ) {
                    focusedID = nil
                    onToggleFullScreen()
                }
                // Centred on the heading's first line and tucked ~16pt from
                // the card's corner, without pushing the heading or the
                // first line of script down.
                .padding(.vertical, -8)
                .padding(.trailing, -6)
            }
        }
    }

    /// The shared heading. Tapping it opens the same sheet as the Plan tab.
    private var headingLine: some View {
        let formatted = heading.formatted.trimmingCharacters(in: .whitespaces)
        return Button(action: onEditHeading) {
            VStack(alignment: .leading, spacing: 4) {
                Text(formatted.isEmpty ? L10n.ScriptCopy.headingUnset : formatted.uppercased())
                    .font(ScriptFont.font)
                    .fontWeight(.bold)
                    .foregroundStyle(formatted.isEmpty ? palette.textMuted : palette.textPrimary)
                    .multilineTextAlignment(.leading)
                if formatted.isEmpty {
                    Text(L10n.ScriptCopy.headingHint)
                        .font(.caption)
                        .foregroundStyle(palette.accent)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var startButton: some View {
        ScriptStartCard(pageWidth: pageWidth) {
            insert(ScriptElement(kind: .action), at: 0)
        }
        .padding(.top, 6)
    }

    /// Tap to flip between page eighths and approximate screen time.
    private var pageFooter: some View {
        let eighths = ScriptPageEstimate.eighths(heading: heading, elements: elements)
        let label = showsScreenTime
            ? L10n.ScriptCopy.screenTime(eighths: eighths)
            : L10n.ScriptCopy.pageEstimate(eighths: eighths)
        return HStack(spacing: 4) {
            Spacer()
            // The stage chip lives only beside the Write headline (user's call).
            Button {
                Haptics.selection()
                withAnimation(.smooth(duration: 0.25)) { showsScreenTime.toggle() }
            } label: {
                Label(label, systemImage: showsScreenTime ? "clock" : "doc.text")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(palette.textMuted)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(palette.textMuted.opacity(0.1), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityHint(L10n.ScriptCopy.footerHint)
        }
        // Full screen: more air between the last typed line and the chips (user's call).
        .padding(.top, isFullScreen ? 28 : 8)
    }

    /// Blank line between paragraphs; a speech block stays tight.
    private func topGap(before element: ScriptElement) -> CGFloat {
        [.dialogue, .parenthetical].contains(element.kind) ? -10 : 0
    }

    // MARK: - Notices (cast linking, mid-scene heading)

    @ViewBuilder
    private func notice(for element: ScriptElement) -> some View {
        if element.kind == .action, let note = introductionNote,
           note.elementID == element.id, note.text == element.text {
            introductionBanner(note)
        } else if element.kind == .character, focusedID != element.id {
            let name = Fountain.baseName(element.text)
            if !name.isEmpty {
                if let match = character(named: name) {
                    if !scene.castIDs.contains(match.uuid) { castPrompt(for: match, name: name) }
                } else {
                    noticeText(L10n.ScriptCopy.notInCharacters(name), icon: "person.fill.questionmark")
                }
            }
        } else if element.kind == .heading, !element.text.isEmpty {
            noticeText(L10n.ScriptCopy.newLocation, icon: "film")
        }
    }

    private func introductionBanner(_ note: IntroductionNote) -> some View {
        IntroductionBanner(note: note) { undoIntroduction(note) }
            .transition(.opacity)
    }

    private func castPrompt(for character: Character, name: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "person.badge.plus").foregroundStyle(palette.accent)
            Text(L10n.ScriptCopy.addToCast(name))
                .foregroundStyle(palette.textPrimary)
            Spacer(minLength: 4)
            Button(L10n.ScriptCopy.addAction) {
                Haptics.lightImpact()
                onCast(character)
            }
            .fontWeight(.semibold)
            .foregroundStyle(palette.accent)
        }
        .font(.caption)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(palette.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }

    private func noticeText(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.caption)
            .foregroundStyle(palette.textMuted)
    }

    private func character(named name: String) -> Character? {
        cast.first { Fountain.baseName($0.name) == name }
    }
}

// MARK: - Editing

extension SceneScriptEditor {
    private var focusedIndex: Int? {
        guard let focusedID else { return nil }
        return elements.firstIndex { $0.id == focusedID }
    }

    private func insert(_ element: ScriptElement, at index: Int) {
        elements.insert(element, at: min(index, elements.count))
        Task { @MainActor in focusedID = element.id }
    }

    private func handleReturn(on id: UUID, before: String, after: String) {
        guard let index = elements.firstIndex(where: { $0.id == id }) else { return }
        let kind = elements[index].kind
        let isBlank = before.trimmingCharacters(in: .whitespaces).isEmpty && after.isEmpty
        // Return on an empty line: non-action becomes action, action stays put.
        if isBlank {
            if kind != .action { elements[index].kind = .action }
            return
        }
        // The text field can report the same Return twice; if the line we'd
        // open already exists (empty, right below), just move into it.
        let next = index + 1
        if after.isEmpty, next < elements.count,
           elements[next].kind == kind.next, elements[next].text.isEmpty {
            elements[index].text = kind.isUppercased ? before.uppercased() : before
            introduceNames(in: id)
            focusedID = elements[next].id
            return
        }
        elements[index].text = kind.isUppercased ? before.uppercased() : before
        introduceNames(in: id)
        insert(ScriptElement(kind: kind.next, text: after), at: index + 1)
    }

    /// Finishing an Action line puts anyone's first appearance in caps.
    private func introduceNames(in id: UUID?) {
        guard let id, let index = elements.firstIndex(where: { $0.id == id }),
              let note = ScriptIntroductions.note(
                for: elements,
                at: index,
                characterNames: cast.map(\.name),
                earlierScripts: earlierScripts,
                declined: declinedIntroductions
              ) else { return }
        // Wait until Return has finished moving focus: rewriting the line
        // while its text view still holds the typed newline collapsed it.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            applyIntroduction(note)
        }
    }

    private func applyIntroduction(_ note: IntroductionNote) {
        guard focusedID != note.elementID,
              let index = elements.firstIndex(where: { $0.id == note.elementID }),
              elements[index].text == note.original else { return }
        // Swap the text and rebuild the field in one un-animated step.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            elements[index].text = note.text
            rowRevisions[note.elementID, default: 0] += 1
            staticRows.insert(note.elementID)
        }
        NSLog("[ScriptIntro] capitalized %@ on row %@", note.names.joined(separator: ","), note.elementID.uuidString)
        Haptics.selection()
        withAnimation(.smooth(duration: 0.2)) { introductionNote = note }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(6))
            if introductionNote == note {
                withAnimation(.smooth(duration: 0.2)) { introductionNote = nil }
            }
        }
    }

    private func undoIntroduction(_ note: IntroductionNote) {
        declinedIntroductions.formUnion(note.keys)
        if let index = elements.firstIndex(where: { $0.id == note.elementID }),
           elements[index].text == note.text {
            elements[index].text = note.original
            staticRows.insert(note.elementID)
            refreshRow(note.elementID)
        }
        Haptics.selection()
        withAnimation(.smooth(duration: 0.2)) { introductionNote = nil }
    }

    /// Rebuilds a line's field once focus has moved on (Return moves focus
    /// on the next tick), so the keyboard never drops.
    private func refreshRow(_ id: UUID) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(60))
            if focusedID == id { return }
            rowRevisions[id, default: 0] += 1
        }
    }

    /// Leaving an empty element removes it, so stray Returns leave no gaps.
    private func dropIfEmpty(_ id: UUID?) {
        guard let id, let index = elements.firstIndex(where: { $0.id == id }) else { return }
        if elements[index].text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            elements.remove(at: index)
        }
    }

    private var elementBar: some View {
        let current = focusedIndex.map { elements[$0] }
        return ScriptElementBar(
            currentKind: current?.kind,
            nameSuggestions: current?.kind == .character ? nameSuggestions(for: current?.text ?? "") : [],
            lineSuggestions: lineSuggestions(),
            onKind: setKind,
            onName: pickName,
            onLine: dropLine,
            onDelete: deleteFocused,
            onDone: { focusedID = nil }
        )
    }

    private func setKind(_ kind: ScriptElementKind) {
        guard let index = focusedIndex else { return }
        elements[index].kind = kind
        if kind.isUppercased { elements[index].text = elements[index].text.uppercased() }
    }

    /// Cast in this scene first, then everyone else, filtered by what's typed.
    private func nameSuggestions(for typed: String) -> [String] {
        let query = Fountain.baseName(typed)
        let inScene = cast.filter { scene.castIDs.contains($0.uuid) }
        let others = cast.filter { !scene.castIDs.contains($0.uuid) }
        let names = (inScene + others).map { Fountain.baseName($0.name) }.filter { !$0.isEmpty }
        let matching = query.isEmpty ? names : names.filter { $0.hasPrefix(query) && $0 != query }
        var unique: [String] = []
        for name in matching where !unique.contains(name) { unique.append(name) }
        return Array(unique.prefix(8))
    }

    private func pickName(_ name: String) {
        guard let index = focusedIndex else { return }
        elements[index].text = name
        let next = index + 1
        if next < elements.count, elements[next].kind == .dialogue {
            focusedID = elements[next].id
        } else {
            insert(ScriptElement(kind: .dialogue), at: next)
        }
    }

    /// The speaking character's Lines to Land, while on their dialogue.
    private func lineSuggestions() -> [String] {
        guard let index = focusedIndex,
              [.dialogue, .parenthetical].contains(elements[index].kind),
              let speaker = elements[..<index].last(where: { $0.kind == .character }),
              let character = character(named: Fountain.baseName(speaker.text)) else { return [] }
        let written = elements.filter { $0.kind == .dialogue }.map(\.text).joined(separator: "\n")
        return scene.engine(for: character.uuid).lines
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: CharacterSet.whitespaces.union(.init(charactersIn: "\"“”"))) }
            .filter { !$0.isEmpty && !written.contains($0) }
    }

    private func dropLine(_ line: String) {
        guard let index = focusedIndex else { return }
        if elements[index].kind == .parenthetical {
            insert(ScriptElement(kind: .dialogue, text: line), at: index + 1)
            return
        }
        let current = elements[index].text.trimmingCharacters(in: .whitespaces)
        elements[index].text = current.isEmpty ? line : "\(current) \(line)"
        Haptics.lightImpact()
    }

    private func deleteFocused() {
        guard let index = focusedIndex else { return }
        elements.remove(at: index)
        focusedID = index > 0 ? elements[index - 1].id : elements.first?.id
    }
}

/// The Write page's round accent control (expand), matching `ExpandableTextField`.
struct ScriptRoundButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void
    @Environment(\.appPalette) private var palette

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.accent)
                .frame(width: 32, height: 32)
                .background(Circle().fill(palette.accent.opacity(0.12)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Offers its child at least `minHeight`, even inside a ScrollView (which
/// never proposes a height), so a flexible page can stretch to fill it.
/// Taller content keeps its own height.
struct StretchToMinHeight: Layout {
    var minHeight: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        let ideal = child.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        let target = max(ideal.height, minHeight)
        let size = child.sizeThatFits(ProposedViewSize(width: proposal.width, height: target))
        return CGSize(width: size.width, height: max(size.height, target))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(
            at: bounds.origin,
            proposal: ProposedViewSize(width: bounds.width, height: bounds.height)
        )
    }
}

/// The inline page sits on a card; full screen is the bare page.
private struct ScriptPageCard: ViewModifier {
    let isCard: Bool
    @Environment(\.appPalette) private var palette

    func body(content: Content) -> some View {
        if isCard {
            let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
            content
                .background(palette.cardSurface)
                .clipShape(shape)
                .overlay(shape.stroke(palette.cardStroke, lineWidth: 1))
                .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
        } else {
            content
        }
    }
}

/// Rough page length: ~55 lines a page, Courier 12pt widths per element.
enum ScriptPageEstimate {
    static func eighths(heading: SceneHeading, elements: [ScriptElement]) -> Int {
        var lines = 2
        for element in elements {
            let width: Int
            switch element.kind {
            case .dialogue: width = 35
            case .parenthetical: width = 25
            case .character, .transition: width = 60
            case .heading, .action: width = 60
            }
            let count = max(element.displayText.count, 1)
            lines += Int((Double(count) / Double(width)).rounded(.up))
            if ![.dialogue, .parenthetical].contains(element.kind) { lines += 1 }
        }
        return max(Int((Double(lines) / 55 * 8).rounded(.up)), 1)
    }
}
