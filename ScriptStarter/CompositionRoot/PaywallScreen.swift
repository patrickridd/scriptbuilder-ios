//
//  PaywallScreen.swift
//  ScriptStarter
//
//  The ScriptBuilder Pro paywall as a plain SwiftUI view. `AppRootView`
//  presents it as a full-screen cover whenever `AppModel.isPaywallPresented`
//  flips on — no view-controller hunting required.
//

import DesignSystem
import FeaturePaywall
import SwiftUI

struct PaywallScreen: View {
    let store: any PaywallStore
    let onFinished: () -> Void

    var body: some View {
        PaywallView(
            configuration: Self.configuration,
            store: store,
            onFinished: onFinished
        )
        .appPalette(.default)
        .presentationBackground(Color(uiColor: .systemBackground))
    }

    private static var configuration: PaywallConfiguration {
        PaywallConfiguration.scriptBuilderPro(
            termsURL: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"),
            privacyURL: URL(string: "https://www.scriptbuilderapp.com/_files/ugd/b622d0_f5722cd213394590bbd181559a0af540.pdf")
        )
    }
}
