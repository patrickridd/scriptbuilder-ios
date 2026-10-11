//
//  ScriptBuilderApp.swift
//  ScriptStarter
//
//  SwiftUI app entry point. Replaces the former UIKit `AppDelegate` +
//  `SceneDelegate` pair: SDK setup happens in `init`, `AppModel` owns every
//  app-lifetime dependency and the login/home route, and `AppRootView` renders
//  that route, presents the paywall and forwards sign-in redirect URLs.
//

import DesignSystem
import FirebaseAuthData
import FirebaseData
import SwiftUI

@main
struct ScriptBuilderApp: App {
    @StateObject private var model: AppModel

    init() {
        // Must run before anything touches Firebase, so it happens here rather
        // than inside `AppModel` (whose services talk to Firebase on creation).
        // One call: configures Firebase + Google Sign-In from GoogleService-Info.plist.
        FirebaseAuthService.configure()
        FirebaseDataPersistence.enableDiskPersistence()
        _model = StateObject(wrappedValue: AppModel())
    }

    var body: some Scene {
        WindowGroup {
            AppRootView(model: model)
        }
    }
}

/// Swaps between the sign-in flow and the signed-in shell, and hosts the
/// app-wide presentations that used to be UIKit glue.
struct AppRootView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        routedContent
            .preferredColorScheme(model.colorScheme)
            .fullScreenCover(isPresented: $model.isPaywallPresented) {
                PaywallScreen(store: model.store) {
                    model.isPaywallPresented = false
                }
            }
            .onOpenURL { url in model.handleOpenURL(url) }
            .onAppear { model.applyWindowAppearance() }
    }

    @ViewBuilder
    private var routedContent: some View {
        switch model.route {
        case .login:
            model.makeLoginView()
        case .home:
            model.makeHomeView()
        }
    }
}

// MARK: - UIDBox

/// Thread-safe holder for the current user's id. The repository's
/// `uidProvider` closure is `@Sendable` and may be invoked off the main actor
/// (e.g. inside an RTDB observer), so access is guarded by a lock.
final class UIDBox: @unchecked Sendable {
    private let lock = NSLock()
    private var storedUID: String?

    var uid: String? {
        get { lock.withLock { storedUID } }
        set { lock.withLock { storedUID = newValue } }
    }
}
