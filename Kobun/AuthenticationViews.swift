import SwiftUI
import PhotosUI
import FirebaseAuth

struct AuthRootView: View {
    @EnvironmentObject private var auth: AuthViewModel

    var body: some View {
        Group {
            if auth.isLoading { ProgressView() }
            else if auth.user == nil { LoginView() }
            else { ContentView() }
        }
        .tint(KobunPalette.wine)
    }
}

struct ProfileAvatarView: View {
    let profile: KobunProfile
    let size: CGFloat

    var body: some View {
        Group {
            if let url = profile.avatarURL {
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: { placeholder }
            } else { placeholder }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private var placeholder: some View {
        Circle().fill(KobunPalette.slate).overlay {
            Text(String(profile.username.first ?? "を"))
                .font(.system(size: size * 0.42, weight: .bold, design: .serif))
                .foregroundStyle(.white)
        }
    }
}

struct LoginView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var showingRegister = false
    @State private var busy = false

    var body: some View {
        GeometryReader { proxy in
            let sourceSize = CGSize(width: 1206, height: 2622)
            let scale = max(proxy.size.width / sourceSize.width, proxy.size.height / sourceSize.height)
            let imageSize = CGSize(width: sourceSize.width * scale, height: sourceSize.height * scale)
            let offsetX = (proxy.size.width - imageSize.width) / 2
            let offsetY = (proxy.size.height - imageSize.height) / 2

            ZStack(alignment: .topLeading) {
                Image("LoginBackground")
                    .resizable()
                    .frame(width: imageSize.width, height: imageSize.height)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)

                // 上端の装飾は画面全体のaspectFillとは分け、元画像の上端から
                // 横幅基準で描画する。これにより小型端末でも花や雲が切れない。
                ReferenceTopSlice(height: min(proxy.size.height * 0.29, 390))

                ReferenceLoginField(placeholder: "メールアドレス", text: $email, secure: false)
                    .frame(width: 983 * scale, height: 155 * scale)
                    .position(x: offsetX + 603 * scale, y: offsetY + 929 * scale)
                ReferenceLoginField(placeholder: "パスワード", text: $password, secure: true)
                    .frame(width: 983 * scale, height: 155 * scale)
                    .position(x: offsetX + 603 * scale, y: offsetY + 1125 * scale)

                Button {
                    Task { busy = true; _ = await auth.signIn(email: email, password: password); busy = false }
                } label: {
                    Group {
                        if busy { ProgressView().tint(.white) }
                        else { Text("ログイン") }
                    }
                    .font(.system(size: 22, design: .serif))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(width: 983 * scale, height: 155 * scale)
                .background(
                    email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty || busy
                        ? Color(red: 0.85, green: 0.85, blue: 0.85)
                        : Color(red: 0.05, green: 0.52, blue: 0.95)
                )
                .position(x: offsetX + 603 * scale, y: offsetY + 1368 * scale)
                .disabled(email.isEmpty || password.isEmpty || busy)
                .opacity(email.isEmpty || password.isEmpty ? 0.75 : 1)

                HStack(spacing: 4) {
                    Text("アカウントをお持ちでない場合")
                    Button("登録はこちら") { showingRegister = true }
                        .fontWeight(.bold)
                        .underline()
                }
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .layoutPriority(1)
                .frame(width: proxy.size.width, height: 110 * scale)
                .background(Color(red: 0.71, green: 0.37, blue: 0.36))
                .position(x: proxy.size.width / 2, y: offsetY + 1560 * scale)

                if let message = auth.errorMessage {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .frame(width: proxy.size.width - 40)
                        .position(x: proxy.size.width / 2, y: offsetY + 1700 * scale)
                }
            }
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showingRegister) { RegisterView() }
    }
}

private struct ReferenceLoginField: View {
    let placeholder: String
    @Binding var text: String
    let secure: Bool

    var body: some View {
        Group {
            if secure { SecureField(placeholder, text: $text) }
            else {
                TextField(placeholder, text: $text)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
            }
        }
        .font(.system(size: 22, design: .serif))
        .foregroundStyle(.white)
        .tint(.white)
        .padding(.horizontal, 30)
        .background(Color(red: 0.87, green: 0.55, blue: 0.51))
    }
}

private struct ReferenceTopSlice: View {
    let height: CGFloat

    var body: some View {
        GeometryReader { proxy in
            Image("LoginBackground")
                .resizable()
                .frame(
                    width: proxy.size.width,
                    height: proxy.size.width * 2622 / 1206,
                    alignment: .top
                )
                .frame(width: proxy.size.width, height: height, alignment: .top)
                .clipped()
        }
        .frame(height: height)
    }
}

private struct LoginField: View {
    let systemImage: String
    let placeholder: String
    @Binding var text: String
    let isSecure: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(KobunPalette.wine)
                .frame(width: 20)
            if isSecure {
                SecureField(placeholder, text: $text)
            } else {
                TextField(placeholder, text: $text)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct LoginIllustrationBackground: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color(red: 0.71, green: 0.37, blue: 0.36)
                Circle()
                    .fill(Color(red: 0.96, green: 0.89, blue: 0.77))
                    .frame(width: 240, height: 240)
                    .position(x: proxy.size.width * 0.22, y: proxy.size.height * 0.16)
                Circle()
                    .fill(Color(red: 0.09, green: 0.27, blue: 0.33))
                    .frame(width: 210, height: 210)
                    .position(x: proxy.size.width * 0.82, y: proxy.size.height * 0.13)
                DecorativeStar(color: Color(red: 0.50, green: 0.58, blue: 0.50), scale: 1.15)
                    .position(x: proxy.size.width * 0.82, y: proxy.size.height * 0.18)
                DecorativeStar(color: Color(red: 0.71, green: 0.37, blue: 0.36), scale: 0.8)
                    .position(x: proxy.size.width * 0.22, y: proxy.size.height * 0.80)
                DecorativeStar(color: Color(red: 0.50, green: 0.58, blue: 0.50), scale: 0.85)
                    .position(x: proxy.size.width * 0.84, y: proxy.size.height * 0.82)
            }
        }
    }
}

private struct DecorativeStar: View {
    let color: Color
    let scale: CGFloat

    var body: some View {
        ZStack {
            ForEach(0..<12, id: \.self) { index in
                Capsule()
                    .fill(color)
                    .frame(width: 5 * scale, height: 72 * scale)
                    .rotationEffect(.degrees(Double(index) * 30))
            }
            Circle().fill(color).frame(width: 16 * scale, height: 16 * scale)
        }
        .opacity(0.9)
    }
}

struct RegisterView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var username = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var avatarData: Data?
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                Section("プロフィール") {
                    TextField("ユーザー名", text: $username)
                    PhotosPicker("アイコンを選択", selection: $photoItem, matching: .images)
                }
                Section("ログイン情報") {
                    TextField("メールアドレス", text: $email).textInputAutocapitalization(.never).keyboardType(.emailAddress)
                    SecureField("パスワード（6文字以上）", text: $password)
                }
                Button(busy ? "登録中…" : "登録する") {
                    Task {
                        busy = true
                        if await auth.register(email: email, password: password, username: username, avatarData: avatarData) { dismiss() }
                        busy = false
                    }
                }
                .frame(maxWidth: .infinity)
                .disabled(email.isEmpty || password.count < 6 || username.isEmpty || busy)
                if let message = auth.errorMessage { Text(message).foregroundStyle(.red).font(.footnote) }
            }
            .navigationTitle("新規登録")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } } }
            .task(id: photoItem) { avatarData = try? await photoItem?.loadTransferable(type: Data.self) }
        }
    }
}

struct AccountView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthViewModel
    @State private var showingEdit = false
    @State private var showingDelete = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        ProfileAvatarView(profile: auth.profile, size: 64)
                        VStack(alignment: .leading) {
                            Text(auth.profile.username).font(.headline)
                            Text(auth.user?.email ?? "").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("操作") {
                    Button("プロフィールを編集") { showingEdit = true }
                    Button("ログアウト", role: .destructive) { auth.signOut(); dismiss() }
                    Button("アカウントを削除", role: .destructive) { showingDelete = true }
                }
            }
            .navigationTitle("アカウント")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } } }
            .sheet(isPresented: $showingEdit) { EditProfileView() }
            .sheet(isPresented: $showingDelete) { DeleteAccountView() }
        }
    }
}

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthViewModel
    @State private var username = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var avatarData: Data?
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("ユーザー名", text: $username)
                PhotosPicker("アイコンを変更", selection: $photoItem, matching: .images)
                Button(busy ? "保存中…" : "保存") {
                    Task { busy = true; if await auth.updateProfile(username: username, avatarData: avatarData) { dismiss() }; busy = false }
                }
                .disabled(username.isEmpty || busy)
                if let message = auth.errorMessage {
                    Text(message).foregroundStyle(.red).font(.footnote)
                }
            }
            .navigationTitle("プロフィール編集")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } } }
            .onAppear { username = auth.profile.username }
            .task(id: photoItem) { avatarData = try? await photoItem?.loadTransferable(type: Data.self) }
        }
    }
}

struct DeleteAccountView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthViewModel
    @State private var password = ""
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                Text("削除するとアカウントを元に戻せません。確認のためパスワードを入力してください。")
                    .font(.footnote)
                SecureField("パスワード", text: $password)
                Button("アカウントを削除", role: .destructive) {
                    Task { busy = true; if await auth.deleteAccount(password: password) { dismiss() }; busy = false }
                }
                .disabled(password.isEmpty || busy)
                if let message = auth.errorMessage { Text(message).foregroundStyle(.red).font(.footnote) }
            }
            .navigationTitle("アカウント削除")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } } }
        }
    }
}
