import Foundation
import FirebaseFirestore

// Loads, adds, updates and deletes accounts in Firestore: users/{uid}/accounts
class VaultStore: ObservableObject {
    @Published var accounts: [Account] = []
    @Published var errorMessage = ""

    // The logged-in user's "accounts" collection
    private func collection(_ uid: String) -> CollectionReference {
        return Firestore.firestore().collection("users").document(uid).collection("accounts")
    }

    @MainActor
    func load(auth: AuthManager) async {
        guard let uid = auth.uid else { return }
        do {
            let snapshot = try await collection(uid).getDocuments()
            accounts = sorted(snapshot.documents.map { toAccount(id: $0.documentID, data: $0.data()) })
            errorMessage = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    func add(_ account: Account, auth: AuthManager) async {
        guard let uid = auth.uid else { return }
        do {
            // document() makes a new auto id
            let ref = collection(uid).document()
            try await ref.setData([
                "category": account.category,
                "site": account.site,
                "username": account.username,
                "password": account.password,
                "isFavorite": account.isFavorite
            ])
            var saved = account
            saved.id = ref.documentID
            accounts = sorted(accounts + [saved])
            errorMessage = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // Edit feature: change the 4 text fields of an existing account
    @MainActor
    func update(_ account: Account, auth: AuthManager) async {
        guard let uid = auth.uid else { return }
        do {
            try await collection(uid).document(account.id).updateData([
                "category": account.category,
                "site": account.site,
                "username": account.username,
                "password": account.password
            ])
            // Replace the old account in our local list
            if let index = accounts.firstIndex(where: { $0.id == account.id }) {
                accounts[index] = account
            }
            accounts = sorted(accounts)
            errorMessage = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // Favorite feature: flip the star on/off
    @MainActor
    func toggleFavorite(_ account: Account, auth: AuthManager) async {
        guard let uid = auth.uid else { return }
        let newValue = !account.isFavorite
        do {
            try await collection(uid).document(account.id).updateData([
                "isFavorite": newValue
            ])
            if let index = accounts.firstIndex(where: { $0.id == account.id }) {
                accounts[index].isFavorite = newValue
            }
            errorMessage = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    func delete(_ account: Account, auth: AuthManager) async {
        guard let uid = auth.uid else { return }
        do {
            try await collection(uid).document(account.id).delete()
            accounts.removeAll { $0.id == account.id }
            errorMessage = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func clear() {
        accounts = []
        errorMessage = ""
    }

    // MARK: - Helpers

    // isFavorite is optional when reading: old documents without it become false
    private func toAccount(id: String, data: [String: Any]) -> Account {
        return Account(id: id,
                       category: data["category"] as? String ?? "Other",
                       site: data["site"] as? String ?? "",
                       username: data["username"] as? String ?? "",
                       password: data["password"] as? String ?? "",
                       isFavorite: data["isFavorite"] as? Bool ?? false)
    }

    // A to Z by website name
    private func sorted(_ list: [Account]) -> [Account] {
        return list.sorted { $0.site.lowercased() < $1.site.lowercased() }
    }
}
