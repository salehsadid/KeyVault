import Foundation
import UIKit
import FirebaseFirestore

// Profile data of the logged-in user, saved in one Firestore document: users/{uid}
// Fields: displayName, photoBase64, customCategories (all optional when reading)
class ProfileStore: ObservableObject {
    @Published var displayName = ""
    @Published var photo: UIImage?
    @Published var customCategories: [String] = []
    @Published var errorMessage = ""

    // Built-in categories + the ones the user added
    var allCategories: [String] {
        return categories + customCategories
    }

    private func document(_ uid: String) -> DocumentReference {
        return Firestore.firestore().collection("users").document(uid)
    }

    @MainActor
    func load(auth: AuthManager) async {
        guard let uid = auth.uid else { return }
        do {
            let snapshot = try await document(uid).getDocument()
            let data = snapshot.data() ?? [:]
            displayName = data["displayName"] as? String ?? ""
            customCategories = data["customCategories"] as? [String] ?? []
            if let base64 = data["photoBase64"] as? String,
               let imageData = Data(base64Encoded: base64) {
                photo = UIImage(data: imageData)
            } else {
                photo = nil
            }
            errorMessage = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // Each function below returns nil when OK, or an error text.

    @MainActor
    func saveName(_ name: String, auth: AuthManager) async -> String? {
        guard let uid = auth.uid else { return "Not logged in." }
        let clean = name.trimmingCharacters(in: .whitespaces)
        do {
            try await document(uid).setData(["displayName": clean], merge: true)
            displayName = clean
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    // Shrink the photo, turn it into text (base64) and save it in Firestore
    @MainActor
    func savePhoto(_ image: UIImage, auth: AuthManager) async -> String? {
        guard let uid = auth.uid else { return "Not logged in." }
        let small = resized(image, maxSide: 300)
        guard let data = small.jpegData(compressionQuality: 0.6) else {
            return "Could not compress the photo."
        }
        do {
            try await document(uid).setData(["photoBase64": data.base64EncodedString()], merge: true)
            photo = small
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    @MainActor
    func addCategory(_ name: String, auth: AuthManager) async -> String? {
        guard let uid = auth.uid else { return "Not logged in." }
        let clean = name.trimmingCharacters(in: .whitespaces)
        if clean.isEmpty {
            return "Category name is empty."
        }
        if allCategories.contains(where: { $0.lowercased() == clean.lowercased() }) {
            return "This category already exists."
        }
        let newList = customCategories + [clean]
        do {
            try await document(uid).setData(["customCategories": newList], merge: true)
            customCategories = newList
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    @MainActor
    func deleteCategory(_ name: String, auth: AuthManager) async -> String? {
        guard let uid = auth.uid else { return "Not logged in." }
        let newList = customCategories.filter { $0 != name }
        do {
            try await document(uid).setData(["customCategories": newList], merge: true)
            customCategories = newList
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    // Used by "Delete my account": removes all accounts + the profile document
    @MainActor
    func deleteAllData(auth: AuthManager) async -> String? {
        guard let uid = auth.uid else { return "Not logged in." }
        do {
            let snapshot = try await document(uid).collection("accounts").getDocuments()
            for doc in snapshot.documents {
                try await doc.reference.delete()
            }
            try await document(uid).delete()
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func clear() {
        displayName = ""
        photo = nil
        customCategories = []
        errorMessage = ""
    }

    // MARK: - Helpers

    // Scale the image down so its longest side is at most maxSide
    private func resized(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let scale = min(maxSide / image.size.width, maxSide / image.size.height, 1)
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
