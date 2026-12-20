import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage

struct KobunProfile {
    var username = ""
    var avatarURL: URL?
}

@MainActor
final class AuthViewModel: ObservableObject {
    @Published private(set) var user: User?
    @Published private(set) var profile = KobunProfile()
    @Published private(set) var isLoading = true
    @Published var errorMessage: String?

    private var authListener: AuthStateDidChangeListenerHandle?

    init() {
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.user = user
                self.isLoading = false
                if let user {
                    await self.loadProfile(for: user)
                } else {
                    self.profile = KobunProfile()
                }
            }
        }
    }

    deinit {
        if let authListener { Auth.auth().removeStateDidChangeListener(authListener) }
    }

    func signIn(email: String, password: String) async -> Bool {
        await perform {
            _ = try await Auth.auth().signIn(withEmail: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
        }
    }

    func register(email: String, password: String, username: String, avatarData: Data?) async -> Bool {
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { errorMessage = "ユーザー名を入力してください。"; return false }
        return await perform {
            let result = try await Auth.auth().createUser(withEmail: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
            let url = try await self.uploadAvatar(avatarData, uid: result.user.uid)
            try await self.saveProfile(uid: result.user.uid, username: name, avatarURL: url)
        }
    }

    func updateProfile(username: String, avatarData: Data?) async -> Bool {
        guard let user else { return false }
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { errorMessage = "ユーザー名を入力してください。"; return false }
        return await perform {
            let url = try await self.uploadAvatar(avatarData, uid: user.uid) ?? self.profile.avatarURL
            try await self.saveProfile(uid: user.uid, username: name, avatarURL: url)
            let request = user.createProfileChangeRequest()
            request.displayName = name
            try await request.commitChanges()
        }
    }

    func signOut() {
        do { try Auth.auth().signOut() } catch { errorMessage = error.localizedDescription }
    }

    func deleteAccount(password: String) async -> Bool {
        guard let user, let email = user.email else { return false }
        return await perform {
            let credential = EmailAuthProvider.credential(withEmail: email, password: password)
            try await user.reauthenticate(with: credential)
            try await Firestore.firestore().collection("users").document(user.uid).delete()
            try? await Storage.storage().reference().child("profileImages/\(user.uid).jpg").delete()
            try await user.delete()
            try? Auth.auth().signOut()
            self.user = nil
            self.profile = KobunProfile()
        }
    }

    private func loadProfile(for user: User) async {
        do {
            let snapshot = try await Firestore.firestore().collection("users").document(user.uid).getDocument()
            let data = snapshot.data() ?? [:]
            profile = KobunProfile(username: data["username"] as? String ?? user.displayName ?? "", avatarURL: URL(string: data["avatarURL"] as? String ?? ""))
        } catch { errorMessage = error.localizedDescription }
    }

    private func saveProfile(uid: String, username: String, avatarURL: URL?) async throws {
        var data: [String: Any] = ["username": username, "updatedAt": FieldValue.serverTimestamp()]
        if let avatarURL { data["avatarURL"] = avatarURL.absoluteString }
        try await Firestore.firestore().collection("users").document(uid).setData(data, merge: true)
        profile = KobunProfile(username: username, avatarURL: avatarURL)
    }

    private func uploadAvatar(_ data: Data?, uid: String) async throws -> URL? {
        guard let data else { return nil }
        let reference = Storage.storage().reference().child("profileImages/\(uid).jpg")
        let metadata = StorageMetadata(); metadata.contentType = "image/jpeg"
        _ = try await reference.putDataAsync(data, metadata: metadata)
        return try await reference.downloadURL()
    }

    private func perform(_ action: @escaping () async throws -> Void) async -> Bool {
        errorMessage = nil
        do { try await action(); return true }
        catch { errorMessage = error.localizedDescription; return false }
    }
}
