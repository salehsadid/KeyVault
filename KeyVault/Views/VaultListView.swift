import SwiftUI

// Main screen: favorites on top, then accounts grouped by category
struct VaultListView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var store: VaultStore
    @EnvironmentObject var profile: ProfileStore

    @State private var showAdd = false                 // controls the Add sheet
    @State private var searchText = ""                 // text in the search bar
    @State private var showDeleteAlert = false         // controls the confirm alert
    @State private var pendingDelete: [Account] = []   // accounts waiting for confirmation

    // Search: all accounts, or only those matching the search text
    private var filteredAccounts: [Account] {
        if searchText.isEmpty {
            return store.accounts
        }
        return store.accounts.filter {
            $0.site.localizedCaseInsensitiveContains(searchText) ||
            $0.username.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationView {
            List {
                if !store.errorMessage.isEmpty {
                    Text(store.errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                }

                if store.accounts.isEmpty {
                    Text("No accounts yet. Tap + to add one.")
                        .foregroundColor(.secondary)
                } else if filteredAccounts.isEmpty {
                    Text("No results for \"\(searchText)\"")
                        .foregroundColor(.secondary)
                }

                // Favorites section first
                accountSection(title: "Favorites",
                               items: filteredAccounts.filter { $0.isFavorite })

                // Then one section per category (built-in + custom)
                ForEach(profile.allCategories, id: \.self) { category in
                    accountSection(title: category,
                                   items: filteredAccounts.filter { $0.category == category && !$0.isFavorite })
                }
            }
            .navigationTitle("Key Vault")
            .searchable(text: $searchText, prompt: "Search site or username")
            .toolbar {
                // Profile picture button opens Settings
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationLink(destination: SettingsView()) {
                        AvatarView(image: profile.photo, size: 30)
                    }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    NavigationLink(destination: TipsView()) {
                        Image(systemName: "lightbulb")
                    }
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                // Pass $showAdd as a Binding so the sheet can close itself
                AddAccountView(isPresented: $showAdd)
                    .environmentObject(auth)
                    .environmentObject(store)
                    .environmentObject(profile)
            }
            // Delete confirmation alert
            .alert("Delete account?", isPresented: $showDeleteAlert) {
                Button("Delete", role: .destructive) {
                    let toDelete = pendingDelete
                    Task {
                        for account in toDelete {
                            await store.delete(account, auth: auth)
                        }
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("\(pendingDelete.map { $0.site }.joined(separator: ", ")) will be deleted permanently.")
            }
            .refreshable {
                await store.load(auth: auth)      // pull down to reload
                await profile.load(auth: auth)
            }
            .task {
                await store.load(auth: auth)      // load when the screen appears
                await profile.load(auth: auth)
            }
        }
        .navigationViewStyle(.stack)
    }

    // One list section (used for Favorites and for every category)
    @ViewBuilder
    private func accountSection(title: String, items: [Account]) -> some View {
        if !items.isEmpty {
            Section(header: Text(title)) {
                ForEach(items) { account in
                    NavigationLink(destination: AccountDetailView(account: account)) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(account.site)
                                    .font(.headline)
                                Text(account.username)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if account.isFavorite {
                                Image(systemName: "star.fill")
                                    .foregroundColor(.yellow)
                            }
                        }
                    }
                }
                // Swipe left: do not delete yet, first ask the user
                .onDelete { offsets in
                    pendingDelete = offsets.map { items[$0] }
                    showDeleteAlert = true
                }
            }
        }
    }
}
