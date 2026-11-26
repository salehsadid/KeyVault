import SwiftUI
import UIKit
import PhotosUI

// Round profile picture (or a gray person icon when there is no photo)
struct AvatarView: View {
    let image: UIImage?
    let size: CGFloat

    var body: some View {
        if let image = image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
        } else {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .foregroundColor(.gray)
        }
    }
}

// Account settings: photo, name, email, categories, password, log out, delete
struct SettingsView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var store: VaultStore
    @EnvironmentObject var profile: ProfileStore

    @State private var pickedItem: PhotosPickerItem?   // photo chosen in the picker
    @State private var nameText = ""
    @State private var newCategory = ""
    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var deletePassword = ""
    @State private var showDeleteAlert = false
    @State private var message = ""                    // result text shown on top

    var body: some View {
        Form {
            if !message.isEmpty {
                Section {
                    Text(message)
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }

            // Profile picture + name
            Section(header: Text("Profile")) {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        AvatarView(image: profile.photo, size: 100)
                        PhotosPicker(selection: $pickedItem, matching: .images) {
                            Text("Change Photo")
                        }
                    }
                    Spacer()
                }
                TextField("Display name", text: $nameText)
                Button("Save Name") {
                    Task { await saveName() }
                }
                .buttonStyle(.borderless)
                .disabled(nameText.isEmpty)
            }

            // Email (read only)
            Section(header: Text("Account")) {
                LabeledContent("Email", value: auth.email)
            }

            // Custom categories
            Section(header: Text("My Categories"),
                    footer: Text("Swipe left to delete. A category used by an account cannot be deleted.")) {
                ForEach(profile.customCategories, id: \.self) { name in
                    Text(name)
                }
                .onDelete { offsets in
                    let names = offsets.map { profile.customCategories[$0] }
                    Task { await deleteCategories(names) }
                }
                HStack {
                    TextField("New category", text: $newCategory)
                    Button("Add") {
                        Task { await addCategory() }
                    }
                    .buttonStyle(.borderless)
                    .disabled(newCategory.isEmpty)
                }
            }

            // Change password
            Section(header: Text("Change Password")) {
                SecureField("Current password", text: $currentPassword)
                SecureField("New password (6+ characters)", text: $newPassword)
                Button("Update Password") {
                    Task { await updatePassword() }
                }
                .buttonStyle(.borderless)
                .disabled(currentPassword.isEmpty || newPassword.count < 6)
            }

            // Log out
            Section {
                Button("Log Out", role: .destructive) {
                    store.clear()
                    profile.clear()
                    auth.logOut()
                }
            }

            // Delete account
            Section(header: Text("Danger Zone"),
                    footer: Text("This deletes your login and all saved accounts forever.")) {
                SecureField("Enter password to confirm", text: $deletePassword)
                Button("Delete My Account", role: .destructive) {
                    showDeleteAlert = true
                }
                .buttonStyle(.borderless)
                .disabled(deletePassword.isEmpty)
            }
        }
        .navigationTitle("Settings")
        .onAppear {
            nameText = profile.displayName
        }
        .onChange(of: profile.displayName) { newValue in
            nameText = newValue
        }
        .onChange(of: pickedItem) { newItem in
            Task { await loadPhoto(newItem) }
        }
        .alert("Delete account?", isPresented: $showDeleteAlert) {
            Button("Delete Forever", role: .destructive) {
                Task { await deleteMyAccount() }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("All your saved accounts will be deleted permanently.")
        }
    }

    // MARK: - Actions (@MainActor because they change @State after await)

    @MainActor
    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item = item else { return }
        if let data = try? await item.loadTransferable(type: Data.self),
           let image = UIImage(data: data) {
            if let error = await profile.savePhoto(image, auth: auth) {
                message = error
            } else {
                message = "Photo updated."
            }
        } else {
            message = "Could not load the photo."
        }
    }

    @MainActor
    private func saveName() async {
        if let error = await profile.saveName(nameText, auth: auth) {
            message = error
        } else {
            message = "Name saved."
        }
    }

    @MainActor
    private func addCategory() async {
        if let error = await profile.addCategory(newCategory, auth: auth) {
            message = error
        } else {
            message = "Category added."
            newCategory = ""
        }
    }

    @MainActor
    private func deleteCategories(_ names: [String]) async {
        for name in names {
            // Do not delete a category that an account still uses
            if store.accounts.contains(where: { $0.category == name }) {
                message = "\"\(name)\" is used by an account. Move or delete those accounts first."
            } else if let error = await profile.deleteCategory(name, auth: auth) {
                message = error
            } else {
                message = "Category deleted."
            }
        }
    }

    @MainActor
    private func updatePassword() async {
        if let error = await auth.changePassword(current: currentPassword, new: newPassword) {
            message = error
        } else {
            message = "Password updated."
            currentPassword = ""
            newPassword = ""
        }
    }

    @MainActor
    private func deleteMyAccount() async {
        // 1. check the password  2. delete Firestore data  3. delete the login
        if let error = await auth.checkPassword(deletePassword) {
            message = error
            return
        }
        if let error = await profile.deleteAllData(auth: auth) {
            message = error
            return
        }
        if let error = await auth.deleteUser() {
            message = error
            return
        }
        // Success: the auth listener sends the user back to the login screen
        store.clear()
        profile.clear()
    }
}
