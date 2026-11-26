import SwiftUI

// Sheet for editing an existing account
struct EditAccountView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var store: VaultStore
    @EnvironmentObject var profile: ProfileStore

    let account: Account                    // the account we are editing
    @Binding var isPresented: Bool          // closes the sheet

    // Form values (filled with the old values in init)
    @State private var category: String
    @State private var site: String
    @State private var username: String
    @State private var password: String
    @State private var isSaving = false

    // Copy the old values into the @State fields
    init(account: Account, isPresented: Binding<Bool>) {
        self.account = account
        self._isPresented = isPresented
        _category = State(initialValue: account.category)
        _site = State(initialValue: account.site)
        _username = State(initialValue: account.username)
        _password = State(initialValue: account.password)
    }

    var body: some View {
        NavigationView {
            Form {
                Picker("Category", selection: $category) {
                    ForEach(profile.allCategories, id: \.self) { name in
                        Text(name)
                    }
                }

                TextField("Website or app", text: $site)

                TextField("Username or email", text: $username)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)

                // Reuses PasswordField from AddAccountView.swift
                PasswordField(password: $password)
            }
            .navigationTitle("Edit Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .disabled(site.isEmpty || password.isEmpty || isSaving)
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    @MainActor   // so the @State changes below happen on the main thread
    private func save() {
        isSaving = true
        // Same id, new values. Keep the old favorite status.
        let updated = Account(id: account.id, category: category, site: site,
                              username: username, password: password,
                              isFavorite: account.isFavorite)
        Task {
            await store.update(updated, auth: auth)
            isSaving = false
            isPresented = false
        }
    }
}
