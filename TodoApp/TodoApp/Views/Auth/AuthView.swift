import SwiftUI

// MARK: - AuthView (Phone Input)

struct AuthView: View {
    @EnvironmentObject private var authVM: AuthViewModel

    var body: some View {
        NavigationStack {
            switch authVM.screen {
            case .phoneInput:
                PhoneInputView()
            case .codeInput:
                CodeInputView()
            case .authenticated:
                EmptyView() // Handled by ContentView routing
            }
        }
    }
}

// MARK: - PhoneInputView

private struct PhoneInputView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Spacer(minLength: 40)

                // Hero
                Image(systemName: "checkmark.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 80, height: 80)
                    .foregroundStyle(.tint)

                VStack(spacing: 8) {
                    Text("Welcome to ToDo")
                        .font(.largeTitle.bold())
                    Text("Enter your phone number to get started.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Phone field
                VStack(alignment: .leading, spacing: 8) {
                    Text("Phone Number")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("+1 555 000 0000", text: $authVM.phoneNumber)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                        .focused($isFocused)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.horizontal)

                if let error = authVM.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button(action: authVM.sendCode) {
                    Group {
                        if authVM.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Send Code")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.tint)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(authVM.isLoading || authVM.phoneNumber.isEmpty)
                .padding(.horizontal)

                Spacer()
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { isFocused = true }
    }
}

// MARK: - CodeInputView

private struct CodeInputView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Spacer(minLength: 40)

                Image(systemName: "message.badge.filled.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 80, height: 80)
                    .foregroundStyle(.tint)

                VStack(spacing: 8) {
                    Text("Verify Your Number")
                        .font(.largeTitle.bold())
                    Text("Enter the 6-digit code sent to\n\(authVM.phoneNumber)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Code field
                VStack(alignment: .leading, spacing: 8) {
                    Text("Verification Code")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("123456", text: $authVM.verificationCode)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .focused($isFocused)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.horizontal)

                if let error = authVM.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button(action: authVM.verifyCode) {
                    Group {
                        if authVM.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text("Verify")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.tint)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(authVM.isLoading || authVM.verificationCode.count != 6)
                .padding(.horizontal)

                Button("Resend Code", action: authVM.resendCode)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Spacer()
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { isFocused = true }
    }
}

#Preview {
    AuthView()
        .environmentObject(AuthViewModel())
}
