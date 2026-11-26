import Foundation
import FirebaseAuth

// Handles sign up, log in, log out, change password and delete user
class AuthManager: ObservableObject {
    @Published var uid: String?          // nil = logged out
    @Published var email = ""
    @Published var errorMessage = ""
    @Published var isLoading = false

    private var handle: AuthStateDidChangeListenerHandle?

    init() {
        // Firebase remembers the login after restart
        uid = Auth.auth().currentUser?.uid
        email = Auth.auth().currentUser?.email ?? ""

        // Called every time the user logs in or out
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            self?.uid = user?.uid
            self?.email = user?.email ?? ""
        }
    }

    @MainActor
    func signUp(email: String, password: String) async {
        isLoading = true
        errorMessage = ""
        do {
            _ = try await Auth.auth().createUser(withEmail: email, password: password)
        } catch {
            errorMessage = friendly(error)
        }
        isLoading = false
    }

    @MainActor
    func logIn(email: String, password: String) async {
        isLoading = true
        errorMessage = ""
        do {
            _ = try await Auth.auth().signIn(withEmail: email, password: password)
        } catch {
            errorMessage = friendly(error)
        }
        isLoading = false
    }

    func logOut() {
        try? Auth.auth().signOut()       // the listener sets uid to nil
    }

    // MARK: - Settings features
    // These return nil when OK, or an error text when something fails.

    // Change password: Firebase needs the old password again first
    func changePassword(current: String, new: String) async -> String? {
        guard let user = Auth.auth().currentUser else { return "Not logged in." }
        do {
            try await reauthenticate(password: current)
            try await user.updatePassword(to: new)
            return nil
        } catch {
            return friendly(error)
        }
    }

    // Only checks that the password is correct (used before deleting the account)
    func checkPassword(_ password: String) async -> String? {
        do {
            try await reauthenticate(password: password)
            return nil
        } catch {
            return friendly(error)
        }
    }

    // Deletes the Firebase user. The listener then sets uid to nil.
    func deleteUser() async -> String? {
        guard let user = Auth.auth().currentUser else { return "Not logged in." }
        do {
            try await user.delete()
            return nil
        } catch {
            return friendly(error)
        }
    }

    // Log in again with email + password to prove it is really the user
    private func reauthenticate(password: String) async throws {
        guard let user = Auth.auth().currentUser, let email = user.email else { return }
        let credential = EmailAuthProvider.credential(withEmail: email, password: password)
        _ = try await user.reauthenticate(with: credential)
    }

    // Turns Firebase error codes into readable text
    private func friendly(_ error: Error) -> String {
        let code = AuthErrorCode.Code(rawValue: (error as NSError).code)
        switch code {
        case .emailAlreadyInUse:
            return "This email is already registered."
        case .invalidEmail:
            return "Please enter a valid email."
        case .weakPassword:
            return "Password must be at least 6 characters."
        case .wrongPassword, .userNotFound, .invalidCredential:
            return "Wrong email or password."
        case .requiresRecentLogin:
            return "Please log out, log in again and retry."
        case .operationNotAllowed:
            return "Enable Email/Password in Firebase Console > Authentication."
        case .networkError:
            return "No internet connection."
        default:
            return error.localizedDescription
        }
    }
}
