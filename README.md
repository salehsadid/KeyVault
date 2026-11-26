# Key Vault 🔐

A minimal SwiftUI app to organize online account credentials by category.

- **Login / Sign up** with Firebase Authentication (Firebase SDK)
- **Accounts by category**, saved in Cloud Firestore (Firebase SDK)
- **NavigationLink** to an account detail screen
- **JSON parsing** of password security tips from a bundled `tips.json`
- **@State / @Binding** for forms, toggles and the Add sheet

Built for: **Xcode 14.1, Swift 5.7, iOS 16 Simulator**.
Dependency: **firebase-ios-sdk 10.24.0** (added with Swift Package Manager, see Part B).

**Bundle ID: `com.sadid.KeyVault`** (same in Xcode and in Firebase)

---

## Project structure

```
KeyVault/
├── README.md
├── KeyVault.xcodeproj           <- double-click to open in Xcode
├── KeyVaultTests/, KeyVaultUITests/   (Xcode template tests)
└── KeyVault/
    ├── KeyVaultApp.swift        app entry, FirebaseApp.configure(), login switch
    ├── GoogleService-Info.plist Firebase settings (already added)
    ├── tips.json                security tips (parsed with JSONDecoder)
    ├── Models/
    │   ├── Account.swift        one saved credential + category list
    │   └── Tip.swift            one tip (Codable)
    ├── Services/
    │   ├── AuthManager.swift    sign up, log in, log out (FirebaseAuth)
    │   └── VaultStore.swift     load / add / delete accounts (FirebaseFirestore)
    └── Views/
        ├── AuthView.swift
        ├── VaultListView.swift
        ├── AddAccountView.swift   (also contains PasswordField)
        ├── AccountDetailView.swift
        └── TipsView.swift
```

Firestore data layout (each user only sees their own data):

```
users / {uid} / accounts / {autoId}  ->  { category, site, username, password }
```

---

## Part A – Firebase Console (once, in the browser)

- [ ] iOS app is registered with bundle ID `com.sadid.KeyVault` (already done; the plist is in the project).
- [ ] **Build → Authentication** → Get started → **Sign-in method** → **Email/Password** → Enable → Save.
- [ ] **Build → Firestore Database** → **Create database** → keep the ID `(default)` → pick a location → **production mode** → Create.
- [ ] Firestore → **Rules** tab → replace everything with the rules below → **Publish**.

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/accounts/{accountId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

---

## Part B – Run on the lab Mac

### 1. Open the project

- [ ] Unzip the zip → open the `KeyVault` folder → double-click **KeyVault.xcodeproj**.

### 2. Add the Firebase dependency

- [ ] In Xcode menu: **File → Add Packages…**
- [ ] In the search box (top right) paste:
  `https://github.com/firebase/firebase-ios-sdk`
- [ ] **Dependency Rule:** choose **Exact Version** → type **`10.24.0`**
- [ ] Click **Add Package** and wait (it downloads; can take several minutes in the VM).
- [ ] In the product list, tick only these two, with target **KeyVault**:
  - ✅ **FirebaseAuth**
  - ✅ **FirebaseFirestore**
- [ ] Click **Add Package**.

> ⚠️ Use **Exact Version 10.24.0**. Newer Firebase versions (10.25 and later) need Xcode 15 and will **not** work with Xcode 14.1.

> ⚠️ Don't tick FirebaseAnalytics or the other products. They are not needed and make the download bigger.

### 3. Run

- [ ] At the top of Xcode choose the **KeyVault** scheme and the **iPhone 14** simulator.
- [ ] Press **⌘R**. The first build takes a few minutes.

---

## Demo checklist

- [ ] Sign up with a new email and a 6+ character password → the vault screen opens
- [ ] Log out → log in with a wrong password → red error message
- [ ] Add accounts in at least 3 categories → they appear in the right sections
- [ ] Firebase Console → Firestore → Data: see `users/<uid>/accounts/...`
- [ ] Tap an account → detail screen → eye button reveals the password → Copy Password
- [ ] Swipe left on an account → Delete → it disappears (also in Firestore)
- [ ] Pull down on the list → it reloads
- [ ] Tap the 💡 button → 6 security tips show
- [ ] Stop and re-run the app → still logged in, data still there
- [ ] Log in as a second user → the first user's accounts are not visible

---

## Troubleshooting

| What you see | Likely cause | Fix |
| --- | --- | --- |
| "No such module 'FirebaseCore'" / 'FirebaseAuth' / 'FirebaseFirestore' | Package not added yet, or products not ticked for the KeyVault target | Do Part B step 2. Or: blue project icon → target **KeyVault** → General → **Frameworks, Libraries…** → **+** → add FirebaseAuth and FirebaseFirestore |
| "Dependencies could not be resolved" / package download fails | No internet in the VM, or GitHub slow | Check Safari in the VM. Then **File → Packages → Reset Package Caches**, then **File → Packages → Resolve Package Versions** |
| "package … requires minimum Swift tools version" | A Firebase version newer than 10.24.0 was chosen | Select the project → **Package Dependencies** tab → remove firebase-ios-sdk → add it again with **Exact Version 10.24.0** |
| "Enable Email/Password in Firebase Console > Authentication." | Sign-in method not enabled | Authentication → Sign-in method → Email/Password → Enable |
| "Missing or insufficient permissions." | Firestore rules wrong or not published | Paste the rules from Part A → **Publish** |
| Adding an account spins forever / nothing saves | Firestore database not created | Create the database with ID `(default)` |
| Tips screen is empty | `tips.json` not in target, or JSON typo | Click `tips.json` → File Inspector → tick **KeyVault**; keys must be `id`, `title`, `detail` |
| "Cannot find 'X' in scope" | A file is not in the target | Select the file → File Inspector → tick **KeyVault** |

---

## Known limitations (good viva points)

- Passwords are stored as **plain text** in Firestore. They are protected only by login and security rules; Firebase project admins could read them. A real app would encrypt them on the phone (CryptoKit) before upload.
- No edit screen. To add one: reuse `AddAccountView` with existing values and call `updateData` on the document.
