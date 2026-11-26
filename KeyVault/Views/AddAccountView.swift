import SwiftUI

// Sheet for adding a new account
struct AddAccountView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var store: VaultStore
    @EnvironmentObject var profile: ProfileStore

    // Binding: this view changes the parent's showAdd to close itself
    @Binding var isPresented: Bool

    @State private var category = "Social"
    @State private var site = ""
    @State private var username = ""
    @State private var password = ""
    @State private var isSaving = false

    var body: some View {
        NavigationView {
            Form {
                // Built-in + custom categories
                Picker("Category", selection: $category) {
                    ForEach(profile.allCategories, id: \.self) { name in
                        Text(name)
                    }
                }

                TextField("Website or app", text: $site)

                TextField("Username or email", text: $username)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)

                // Child view edits our password through a Binding
                PasswordField(password: $password)
            }
            .navigationTitle("New Account")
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
        let account = Account(id: "", category: category, site: site,
                              username: username, password: password)
        Task {
            await store.add(account, auth: auth)
            isSaving = false
            isPresented = false
        }
    }
}

// Reusable password field with a show/hide eye button
struct PasswordField: View {
    @Binding var password: String          // owned by the parent
    @State private var isVisible = false   // owned by this view

    var body: some View {
        HStack {
            if isVisible {
                TextField("Password", text: $password)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
            } else {
                SecureField("Password", text: $password)
            }
            Button {
                isVisible.toggle()
            } label: {
                Image(systemName: isVisible ? "eye.slash" : "eye")
            }
            .buttonStyle(.borderless)
        }
    }
}
