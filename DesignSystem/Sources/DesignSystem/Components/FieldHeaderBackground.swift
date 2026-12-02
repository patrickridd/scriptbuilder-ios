import SwiftUI

/// The whisper-quiet tint behind a field's label band. It separates the
/// header from the writing area without turning it into a heavy toolbar.
/// Shared by `ExpandableTextField`, custom beats and scene engine panels so
/// every header band in the editor reads the same.
public struct FieldHeaderBackground: View {
    @Environment(\.appPalette) private var palette

    public init() {}

    public var body: some View {
        ZStack {
            palette.cardSurface
            palette.accent.opacity(0.07)
            palette.textPrimary.opacity(0.04)
        }
    }
}
