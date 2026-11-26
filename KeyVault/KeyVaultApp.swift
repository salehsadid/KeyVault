import SwiftUI
import FirebaseCore

// App entry point.
// Shows the login screen when logged out, the vault when logged in.
@main
struct KeyVaultApp: App {
    @StateObject private var auth: AuthManager
    @StateObject private var store: VaultStore
    @StateObject private var profile: ProfileStore

    init() {
        // Start Firebase first (reads GoogleService-Info.plist)
        FirebaseApp.configure()
        _auth = StateObject(wrappedValue: AuthManager())
        _store = StateObject(wrappedValue: VaultStore())
        _profile = StateObject(wrappedValue: ProfileStore())
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if auth.uid == nil {
                    AuthView()
                } else {
                    VaultListView()
                }
            }
            // Share these objects with every view below
            .environmentObject(auth)
            .environmentObject(store)
            .environmentObject(profile)
        }
    }
}
