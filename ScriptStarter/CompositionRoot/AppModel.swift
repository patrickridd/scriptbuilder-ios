//
//  AppModel.swift
//  ScriptStarter
//
//  The composition root. Owns every app-lifetime dependency (auth, repository,
//  purchase store, review prompt), decides login vs. home, and builds the
//  feature views with their configurations and gates. Views only read the
//  published `route`, `isPaywallPresented` and `interfaceStyle`.
//

import AuthDomain
import Combine
import DesignSystem
import Domain
import FeatureAuth
import FeatureProfile
import FeatureScreenplays
import FirebaseAuthData
import FirebaseData
import GoogleSignIn
import SwiftUI
import UIKit

@MainActor
final class AppModel: ObservableObject {

    enum Route: Equatable {
        case login
        case home
    }

    @Published private(set) var route: Route = .login
    @Published var isPaywallPresented = false
    @Published private(set) var interfaceStyle: InterfaceStyle

    /// The single app-lifetime purchase store, injected into the shell, the
    /// editor gates and the paywall.
    let store = Store()

    /// App-wide logger. Packages depend only on `Domain.AppLogger`.
    let logger: AppLogger = SystemLogger(category: "Gate")

    private let reviewCoordinator = ReviewCoordinator()
    private let firebaseAuthService = FirebaseAuthData.FirebaseAuthService()

    /// The signed-in user's id, read live by the repository on every RTDB call.
    private let uidBox = UIDBox()

    /// Bumped whenever `Store`'s purchase state changes so open editors refresh
    /// their lock chrome live after a purchase, restore or expiration.
    private let editorEntitlementSignal = EditorEntitlementSignal()

    private var authStateTask: Task<Void, Never>?
    private var entitlementCancellable: AnyCancellable?

    /// Live repository scoped to the signed-in user (or the mock on the
    /// Simulator bypass). Built once so the dashboard keeps the same instance
    /// across re-renders.
    private lazy var repository: ScreenplayRepository = {
        if isSimulatorAuthBypassEnabled { return MockScreenplayRepository() }
        let box = uidBox
        return FirebaseData.FirebaseScreenplayRepository(
            uidProvider: { box.uid },
            logger: SystemLogger(category: "Repository")
        )
    }()

    private let authConfiguration = AuthConfiguration(
        appName: "Script Builder",
        logo: Image("AppLogo"),
        loginSubtitle: "From your screen to the silver screen",
        signUpSubtitle: "Create your account to start writing",
        loginFooterPrompt: "New to Script Builder?",
        loginProviders: [.apple, .google, .facebook],   // existing users can still log in with Facebook
        signUpProviders: [.apple, .google]               // Facebook phased out for new sign-ups
    )

    init() {
        interfaceStyle = Self.persistedInterfaceStyle()

        // "App opened" signal so the review trigger can count active days.
        reviewCoordinator.record(.appOpenedOn(date: Date()))

        startObservingAuthState()
        startObservingEntitlements()
        route = initialRoute()
    }

    // MARK: - Routing

    private func initialRoute() -> Route {
        if firebaseAuthService.currentUser != nil { return .home }
        if isSimulatorAuthBypassEnabled {
            // Seed a placeholder uid so the repository can resolve.
            if uidBox.uid == nil { uidBox.uid = "simulator-preview-user" }
            return .home
        }
        return .login
    }

    /// Debug-only escape hatch: Firebase sign-in can't complete on a fresh
    /// Simulator, so the dashboard opens on mock data. Never on device/release.
    private var isSimulatorAuthBypassEnabled: Bool {
        #if targetEnvironment(simulator) && DEBUG
        return true
        #else
        return false
        #endif
    }

    func signOutToLogin() {
        do {
            try firebaseAuthService.signOut()
        } catch {
            logger.error("Sign-out failed: \(error.localizedDescription)")
        }
        route = .login
    }

    func presentPaywall() {
        NSLog("Gate: presenting paywall (already presented: \(isPaywallPresented))")
        isPaywallPresented = true
    }

    /// Sign-in redirects: Google first, then Facebook (via the auth service).
    func handleOpenURL(_ url: URL) {
        if GIDSignIn.sharedInstance.handle(url) { return }
        _ = FirebaseAuthService.handleOpenURL(url)
    }

    // MARK: - Observation

    /// Mirrors the live Firebase session into `uidBox` (covers a session
    /// restored on launch, fresh sign-in and sign-out).
    private func startObservingAuthState() {
        uidBox.uid = firebaseAuthService.currentUser?.id
        let box = uidBox
        let stream = firebaseAuthService.authStateStream()
        authStateTask = Task {
            for await user in stream {
                box.uid = user?.id
            }
        }
    }

    /// Forwards `Store` changes into the editor gate signal. `objectWillChange`
    /// fires before the values settle, so hop a tick before bumping.
    private func startObservingEntitlements() {
        let signal = editorEntitlementSignal
        entitlementCancellable = store.objectWillChange
            .receive(on: RunLoop.main)
            .sink { _ in
                Task { @MainActor in signal.entitlementsDidChange() }
            }
    }

    // MARK: - Appearance

    var colorScheme: ColorScheme? {
        switch interfaceStyle {
        case .defaultSelected: return nil
        case .lightModeSelected: return .light
        case .darkModeSelected: return .dark
        }
    }

    /// `preferredColorScheme(nil)` doesn't always hand control back to the
    /// system after a forced style, so the window override is set as well.
    func applyWindowAppearance() {
        let style = interfaceStyle.systemInterfaceStyle
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
        for window in windows {
            window.overrideUserInterfaceStyle = style
        }
    }

    private func applyProfileInterfaceStyle(_ style: ProfileInterfaceStyle) {
        let selected: InterfaceStyle
        switch style {
        case .system: selected = .defaultSelected
        case .light: selected = .lightModeSelected
        case .dark: selected = .darkModeSelected
        }
        UserDefaults.standard.set(selected.rawValue, forKey: InterfaceStyle.userDefaultsKey)
        interfaceStyle = selected
        applyWindowAppearance()
    }

    private static func persistedInterfaceStyle() -> InterfaceStyle {
        let raw = UserDefaults.standard.integer(forKey: InterfaceStyle.userDefaultsKey)
        return InterfaceStyle(rawValue: raw) ?? .defaultSelected
    }

    /// `nonisolated`: only reads `UserDefaults` and is called from a
    /// `@Sendable` provider the profile invokes on appear.
    nonisolated private static func currentProfileInterfaceStyle() -> ProfileInterfaceStyle {
        let raw = UserDefaults.standard.integer(forKey: InterfaceStyle.userDefaultsKey)
        switch InterfaceStyle(rawValue: raw) ?? .defaultSelected {
        case .defaultSelected: return .system
        case .lightModeSelected: return .light
        case .darkModeSelected: return .dark
        }
    }

    static var appVersionText: String {
        let release = Bundle.main.releaseVersionNumber ?? "1.0"
        let build = Bundle.main.buildVersionNumber ?? "1"
        return "Version \(release) (\(build))"
    }

    // MARK: - Review signals

    /// Running count of screenplays created; the trigger only qualifies on
    /// the 2nd+ screenplay (a sign of real investment).
    private func recordScreenplayCreated() {
        let key = "review.screenplaysCreatedTotal"
        let total = UserDefaults.standard.integer(forKey: key) + 1
        UserDefaults.standard.set(total, forKey: key)
        reviewCoordinator.record(.screenplayCreated(total: total))
    }

    // MARK: - Screens

    func makeLoginView() -> AuthFlowView {
        AuthFlowView(config: authConfiguration, service: firebaseAuthService) { [weak self] user in
            self?.uidBox.uid = user.id
            self?.route = .home
        }
    }
}

// MARK: - Home composition

extension AppModel {

    /// The signed-in shell: `RootShellView` owns navigation and hosts the
    /// dashboard, editor and profile.
    func makeHomeView() -> some View {
        let user = firebaseAuthService.currentUser
        let displayName = user?.displayName ?? "Writer"
        let repository = self.repository
        return RootShellView(
            store: store,
            screenplaysConfig: makeScreenplaysConfig(displayName: displayName),
            profileConfig: makeProfileConfig(user: user, displayName: displayName),
            authService: firebaseAuthService,
            makeScreenplaysView: { config, namespace in
                AnyView(ScreenplaysView(
                    repository: repository,
                    config: config,
                    logo: Image("AppLogo"),
                    transitionNamespace: namespace
                ))
            },
            makeScreenplayContainer: { [weak self] screenplay, onDelete in
                AnyView(ScreenplayContainerView(
                    screenplay: screenplay,
                    repository: repository,
                    gate: self?.makeEditorGate() ?? .unrestricted,
                    onDelete: onDelete,
                    onShared: { [weak self] in
                        self?.reviewCoordinator.record(.screenplayExported)
                    },
                    onOutlineCompleted: { [weak self] in
                        self?.reviewCoordinator.record(.outlineCompleted)
                    }
                ))
            },
            makeNewScreenplay: { [weak self] in
                let screenplay = Domain.Screenplay(title: "Untitled", authorName: displayName)
                Task {
                    do { try await repository.save(screenplay) }
                    catch { NSLog("Create screenplay save failed: \(error.localizedDescription)") }
                }
                self?.recordScreenplayCreated()
                return screenplay
            }
        )
        .appPalette(.default)
    }

    /// The first screenplay (rank 0) is always free; anything past it is gated
    /// until all-access. The shell drives navigation; we only add the paywall.
    private func makeScreenplaysConfig(displayName: String) -> ScreenplaysConfiguration {
        let freeScreenplayLimit = 1
        let store = self.store
        let isIndexRestricted: @Sendable (Int) -> Bool = { index in
            index >= freeScreenplayLimit && !store.allAccessEnabled
        }
        return ScreenplaysConfiguration(
            userDisplayName: displayName,
            isRestricted: isIndexRestricted,
            onOpen: { [weak self] screenplay, rank in
                DispatchQueue.main.async {
                    let gated = rank >= freeScreenplayLimit && !store.allAccessEnabled
                    self?.logger.debug("Gate(onOpen): \(screenplay.title) rank=\(rank) gated=\(gated)")
                    if gated { self?.presentPaywall() }
                }
            },
            onCreate: { [weak self] existingCount in
                NSLog("Gate(onCreate) entry count=\(existingCount) model=\(self == nil ? "nil" : "alive")")
                DispatchQueue.main.async {
                    let gated = existingCount >= freeScreenplayLimit && !store.allAccessEnabled
                    self?.logger.debug("Gate(onCreate): existingCount=\(existingCount) gated=\(gated)")
                    if gated { self?.presentPaywall() }
                }
            }
        )
    }

    private func makeProfileConfig(user: AuthUser?, displayName: String) -> ProfileConfiguration {
        let appStoreURL = "https://apps.apple.com/app/id1358448790"
        return ProfileConfiguration(
            displayName: displayName,
            email: user?.email,
            providerLabel: user?.linkedProviders.first.map { $0.rawValue.capitalized },
            interfaceStyle: Self.currentProfileInterfaceStyle(),
            shareURL: URL(string: appStoreURL),
            reviewURL: URL(string: appStoreURL + "?action=write-review"),
            privacyPolicyURL: URL(string: "https://www.scriptbuilderapp.com/_files/ugd/b622d0_f5722cd213394590bbd181559a0af540.pdf"),
            termsURL: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"),
            appVersionText: Self.appVersionText,
            onSignOut: { [weak self] in
                DispatchQueue.main.async { self?.signOutToLogin() }
            },
            onAccountDeleted: { [weak self] in
                DispatchQueue.main.async { self?.signOutToLogin() }
            },
            onInterfaceStyleChange: { [weak self] style in
                DispatchQueue.main.async { self?.applyProfileInterfaceStyle(style) }
            },
            currentInterfaceStyle: {
                Self.currentProfileInterfaceStyle()
            }
        )
    }

    /// Free tier: 1 character, 1 scene, 1 custom beat per act. A feature
    /// entitlement (Character / Scene Builder) or all-access unlocks it.
    private func makeEditorGate() -> EditorGate {
        let freeCharacterLimit = 1
        let freeSceneLimit = 1
        let freeCustomBeatsPerAct = 1
        let store = self.store
        return EditorGate(
            canAddCharacter: { existingCount in
                let unlocked = store.allAccessEnabled || store.characterFeatureEnabled
                return unlocked || existingCount < freeCharacterLimit
            },
            canAddScene: { existingCount in
                let unlocked = store.allAccessEnabled || store.sceneFeatureEnabled
                return unlocked || existingCount < freeSceneLimit
            },
            canAddCustomBeat: { existingCountInAct in
                store.allAccessEnabled || existingCountInAct < freeCustomBeatsPerAct
            },
            canMoveTemplateBeats: {
                store.allAccessEnabled
            },
            onBlocked: { [weak self] in
                DispatchQueue.main.async { self?.presentPaywall() }
            },
            entitlementSignal: editorEntitlementSignal
        )
    }
}
