import Foundation
import Combine

// MARK: - AuthService Protocol
// Swap the StubAuthService below with FirebaseAuthService once you add
// the Firebase iOS SDK (pod 'Firebase/Auth' or Swift Package).

protocol AuthServiceProtocol {
    /// Initiates SMS code delivery. Returns a verification ID.
    func sendCode(to phoneNumber: String) async throws -> String
    /// Exchanges (verificationID, code) for an authenticated user ID.
    func verifyCode(_ code: String, verificationID: String) async throws -> String
    /// Signs the current user out.
    func signOut() throws
}

// MARK: - Stub Auth Service (development / simulator)

final class StubAuthService: AuthServiceProtocol {

    func sendCode(to phoneNumber: String) async throws -> String {
        // Simulate network delay
        try await Task.sleep(nanoseconds: 1_000_000_000)
        // Returns a fake verification ID; replace with Firebase's verificationID
        return "STUB_VERIFICATION_ID"
    }

    func verifyCode(_ code: String, verificationID: String) async throws -> String {
        try await Task.sleep(nanoseconds: 1_000_000_000)
        guard code == "123456" || code.count == 6 else {
            throw AuthError.invalidCode
        }
        // Returns a fake user UID; Firebase returns a real UID
        return "stub_user_\(UUID().uuidString)"
    }

    func signOut() throws {}
}

// MARK: - Firebase Auth Service (production)
// Uncomment and implement once Firebase is integrated:
//
// import FirebaseAuth
//
// final class FirebaseAuthService: AuthServiceProtocol {
//     func sendCode(to phoneNumber: String) async throws -> String {
//         return try await withCheckedThrowingContinuation { cont in
//             PhoneAuthProvider.provider().verifyPhoneNumber(phoneNumber, uiDelegate: nil) { id, err in
//                 if let err { cont.resume(throwing: err) } else { cont.resume(returning: id!) }
//             }
//         }
//     }
//     func verifyCode(_ code: String, verificationID: String) async throws -> String {
//         let credential = PhoneAuthProvider.provider().credential(
//             withVerificationID: verificationID, verificationCode: code)
//         let result = try await Auth.auth().signIn(with: credential)
//         return result.user.uid
//     }
//     func signOut() throws { try Auth.auth().signOut() }
// }

// MARK: - Errors

enum AuthError: LocalizedError {
    case invalidPhoneNumber
    case invalidCode
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .invalidPhoneNumber: return "Please enter a valid phone number."
        case .invalidCode:        return "The verification code is incorrect."
        case .networkError(let m): return m
        }
    }
}

// MARK: - AuthViewModel

@MainActor
final class AuthViewModel: ObservableObject {

    // MARK: State

    enum Screen { case phoneInput, codeInput, authenticated }

    @Published var screen: Screen = .phoneInput
    @Published var phoneNumber = ""
    @Published var verificationCode = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Persisted user ID
    @Published var userID: String? {
        didSet { UserDefaults.standard.set(userID, forKey: "userID") }
    }

    private let authService: AuthServiceProtocol
    private var verificationID: String?

    init(authService: AuthServiceProtocol = StubAuthService()) {
        self.authService = authService
        self.userID = UserDefaults.standard.string(forKey: "userID")
        if userID != nil { self.screen = .authenticated }
    }

    // MARK: Actions

    func sendCode() {
        guard isValidPhone(phoneNumber) else {
            errorMessage = AuthError.invalidPhoneNumber.errorDescription
            return
        }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                verificationID = try await authService.sendCode(to: formattedPhone)
                screen = .codeInput
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    func verifyCode() {
        guard let vid = verificationID else { return }
        isLoading = true
        errorMessage = nil
        Task {
            do {
                let uid = try await authService.verifyCode(verificationCode, verificationID: vid)
                userID = uid
                screen = .authenticated
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    func signOut() {
        try? authService.signOut()
        userID = nil
        phoneNumber = ""
        verificationCode = ""
        screen = .phoneInput
    }

    func resendCode() {
        verificationCode = ""
        screen = .phoneInput
    }

    // MARK: Helpers

    private var formattedPhone: String {
        // Ensure E.164 format; user must include country code digits.
        let digits = phoneNumber.filter { $0.isNumber }
        return "+\(digits)"
    }

    private func isValidPhone(_ number: String) -> Bool {
        let digits = number.filter { $0.isNumber }
        return digits.count >= 7
    }
}
