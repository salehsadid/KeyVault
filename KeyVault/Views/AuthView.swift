import SwiftUI

// Subtle dot-grid texture drawn with Canvas (no image file needed)
struct DotPattern: View {
    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 22
            var y: CGFloat = 0
            while y < size.height {
                var x: CGFloat = 0
                while x < size.width {
                    let dot = Path(ellipseIn: CGRect(x: x, y: y, width: 2.5, height: 2.5))
                    context.fill(dot, with: .color(Color.gray.opacity(0.28)))
                    x += spacing
                }
                y += spacing
            }
        }
        // Dots fade out in the center, strong near the edges
        .mask(
            RadialGradient(colors: [Color.black.opacity(0.1), Color.black],
                           center: .center,
                           startRadius: 120,
                           endRadius: 520)
        )
        .ignoresSafeArea()
    }
}

// Login and sign-up screen (one screen, toggled by isSignUp)
// Style: minimal, white background with a dot texture
struct AuthView: View {
    @EnvironmentObject var auth: AuthManager

    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false

    private var canSubmit: Bool {
        return !email.isEmpty && password.count >= 6
    }

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            DotPattern()

            VStack(spacing: 28) {
                // Logo on a plain white circle
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 44))
                    .foregroundColor(.blue)
                    .frame(width: 96, height: 96)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 4)

                Text("Key Vault")
                    .font(.largeTitle)
                    .bold()
                    .foregroundColor(.black)

                // Fields with a simple line under them
                VStack(spacing: 20) {
                    VStack(spacing: 6) {
                        TextField("Email", text: $email)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)
                            .keyboardType(.emailAddress)
                        Divider()
                    }

                    VStack(spacing: 6) {
                        SecureField("Password (6+ characters)", text: $password)
                        Divider()
                    }
                }

                if !auth.errorMessage.isEmpty {
                    Text(auth.errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                }

                if auth.isLoading {
                    ProgressView()
                } else {
                    Button {
                        Task {
                            if isSignUp {
                                await auth.signUp(email: email, password: password)
                            } else {
                                await auth.logIn(email: email, password: password)
                            }
                        }
                    } label: {
                        Text(isSignUp ? "Sign Up" : "Log In")
                            .bold()
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(canSubmit ? Color.black : Color.gray.opacity(0.4))
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(!canSubmit)
                }

                Button(isSignUp ? "Have an account? Log in" : "New here? Sign up") {
                    isSignUp.toggle()
                    auth.errorMessage = ""
                }
                .font(.subheadline)
                .foregroundColor(.gray)
            }
            .padding(32)
        }
        // Always light, so the background stays white even in dark mode
        .environment(\.colorScheme, .light)
    }
}
