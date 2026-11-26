import Foundation

// Categories shown in the picker and as list sections
let categories = ["Social", "Email", "Banking", "Shopping", "Other"]

// One saved login
struct Account: Identifiable {
    // Firestore document id (for example "abc123").
    // Empty "" for a new account that is not saved yet.
    var id: String
    var category: String
    var site: String
    var username: String
    var password: String
    // Default false, so old accounts and old code (AddAccountView) still work
    var isFavorite: Bool = false
}
