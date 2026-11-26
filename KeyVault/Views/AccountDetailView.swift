import SwiftUI
import UIKit

// Opened from the list with NavigationLink
struct AccountDetailView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var store: VaultStore
    @EnvironmentObject var profile: ProfileStore

    let account: Account                    // only used to know WHICH account to show

    @State private var showPassword = false
    @State private var copied = false
    @State private var showEdit = false     // controls the Edit sheet

    // Always read the latest version from the store,
    // so edits and star changes show up here immediately
    private var current: Account {
        return store.accounts.first(where: { $0.id == account.id }) ?? account
    }

    var body: some View {
        List {
            LabeledContent("Category", value: current.category)
            LabeledContent("Website", value: current.site)
            LabeledContent("Username", value: current.username)

            HStack {
                Text("Password")
                Spacer()
                Text(showPassword ? current.password : "••••••••")
                    .font(.body.monospaced())
                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                }
                .buttonStyle(.borderless)
            }

            Button(copied ? "Copied!" : "Copy Password") {
                UIPasteboard.general.string = current.password
                copied = true
            }
            .buttonStyle(.borderless)
        }
        .navigationTitle(current.site)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                // Star button (favorite on/off)
                Button {
                    Task {
                        await store.toggleFavorite(current, auth: auth)
                    }
                } label: {
                    Image(systemName: current.isFavorite ? "star.fill" : "star")
                        .foregroundColor(.yellow)
                }
                // Edit button
                Button("Edit") {
                    showEdit = true
                }
            }
        }
        .sheet(isPresented: $showEdit) {
            EditAccountView(account: current, isPresented: $showEdit)
                .environmentObject(auth)
                .environmentObject(store)
                .environmentObject(profile)
        }
    }
}
