//
//  ContentView.swift
//  Kobun
//

import SwiftUI
import Combine

enum KobunPalette {
    static let wine = Color(red: 0.56, green: 0.18, blue: 0.25)
    static let navy = Color(red: 0.10, green: 0.17, blue: 0.29)
    static let slate = Color(red: 0.51, green: 0.59, blue: 0.67)
    static let cream = Color(red: 0.95, green: 0.91, blue: 0.80)
    static let rose = Color(red: 0.66, green: 0.42, blue: 0.40)
    static let ink = Color(red: 0.16, green: 0.14, blue: 0.13)
}

private struct KobunPost: Identifiable {
    let id = UUID()
    let author: String
    let handle: String
    let ancient: String
    let modern: String
    let accent: Color
    let createdAt: String

    static let samples: [KobunPost] = [
        KobunPost(author: "清少納言", handle: "@seishonagon", ancient: "春はあけぼの。やうやう白くなりゆく山ぎは、少しあかりて。", modern: "春は明け方がよい。だんだん白くなっていく山際が、少し明るくなって。", accent: KobunPalette.wine, createdAt: "いま"),
        KobunPost(author: "紫式部", handle: "@murasaki", ancient: "いとをかしきもの、春の夜の月。", modern: "とても趣深いもの、それは春の夜の月。", accent: KobunPalette.navy, createdAt: "12分前"),
        KobunPost(author: "徒然なる人", handle: "@tsurezure", ancient: "つれづれなるままに、日暮らし、硯に向かひて。", modern: "することもなく退屈なまま、一日中、硯に向かって。", accent: KobunPalette.rose, createdAt: "きのう")
    ]
}

struct ContentView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @State private var posts = KobunPost.samples
    @State private var isComposerPresented = false
    @State private var isAccountPresented = false
    @State private var isHistoryPresented = false

    var body: some View {
        GeometryReader { geometry in
            let scale = min(geometry.size.width / 402, 1.35)
            let safeTop = geometry.safeAreaInsets.top
            let horizontalInset = max(23 * scale, (geometry.size.width - 402 * scale) / 2 + 23 * scale)

            ZStack(alignment: .topLeading) {
                Color.white.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 24 * scale) {
                        ForEach(posts) { post in
                            PostCard(post: post)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, horizontalInset)
                    .padding(.top, safeTop + 137 * scale)
                    .padding(.bottom, 112 * scale)
                }

                Text("古文帖")
                    .font(.system(size: 31 * scale, weight: .regular, design: .serif))
                    .foregroundStyle(KobunPalette.navy)
                    .position(x: horizontalInset + 58 * scale, y: safeTop + 47 * scale)

                Button { isAccountPresented = true } label: {
                    ProfileAvatarView(profile: auth.profile, size: 63 * scale)
                }
                .buttonStyle(.plain)
                .frame(width: 63 * scale, height: 63 * scale)
                .position(x: geometry.size.width - horizontalInset - 35 * scale, y: safeTop + 61 * scale)
                .zIndex(2)

                Button { isHistoryPresented = true } label: {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 14 * scale, weight: .medium))
                        .foregroundStyle(KobunPalette.navy.opacity(0.7))
                        .frame(width: 28 * scale, height: 28 * scale)
                        .background(Color(red: 0.85, green: 0.85, blue: 0.85), in: Circle())
                }
                .buttonStyle(.plain)
                .position(x: geometry.size.width - horizontalInset - 78 * scale, y: safeTop + 61 * scale)
                .zIndex(2)

                Button { isComposerPresented = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 29 * scale, weight: .regular))
                        .foregroundStyle(.white)
                        .frame(width: 67 * scale, height: 67 * scale)
                        .background(KobunPalette.wine, in: Circle())
                }
                .accessibilityLabel("新しい投稿")
                .buttonStyle(.plain)
                .position(x: geometry.size.width - horizontalInset - 34 * scale, y: geometry.size.height - safeTop - 48 * scale)
                .zIndex(2)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $isComposerPresented) {
            ComposerView { ancient, modern in
                let name = auth.profile.username.isEmpty ? "あなた" : auth.profile.username
                posts.insert(KobunPost(author: name, handle: "@\(name)", ancient: ancient, modern: modern, accent: KobunPalette.wine, createdAt: "いま"), at: 0)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $isAccountPresented) {
            AccountView()
        }
        .sheet(isPresented: $isHistoryPresented) {
            HistoryView()
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("古文帖")
                    .font(.system(size: 30, weight: .bold, design: .serif))
                    .foregroundStyle(KobunPalette.navy)
                Text("古文でつながる、小さな文壇")
                    .font(.caption)
                    .foregroundStyle(KobunPalette.navy.opacity(0.62))
            }
            Spacer()
            HStack(spacing: 12) {
                Button { isHistoryPresented = true } label: {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(KobunPalette.navy)
                        .frame(width: 38, height: 38)
                        .background(.white.opacity(0.6), in: Circle())
                }
                .buttonStyle(.plain)
                Button { isAccountPresented = true } label: {
                    ProfileAvatarView(profile: auth.profile, size: 42)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var introCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "scroll")
                .font(.system(size: 22))
                .foregroundStyle(KobunPalette.wine)
                .frame(width: 42, height: 42)
                .background(.white.opacity(0.64), in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 4) {
                Text("古文のまま投稿しよう")
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(KobunPalette.ink)
                Text("入力中は下に現代語訳が表示されます。")
                    .font(.caption)
                    .foregroundStyle(KobunPalette.ink.opacity(0.62))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KobunPalette.rose.opacity(0.18), in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct PostCard: View {
    let post: KobunPost
    @State private var isOkashi = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 11) {
                Circle()
                    .fill(post.accent)
                    .frame(width: 70, height: 70)
                    .overlay {
                        Text(String(post.author.prefix(1)))
                            .font(.system(size: 24, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.author)
                        .font(.system(size: 20, weight: .regular, design: .serif))
                    Text("\(post.handle) · \(post.createdAt)")
                        .font(.system(size: 13))
                        .foregroundStyle(.primary)
                }
                Spacer()
                Image(systemName: "ellipsis")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 27)
            .padding(.top, 12)
            .padding(.bottom, 10)

            TabView {
                postPage(text: post.ancient, title: "古文", icon: "book.closed")
                postPage(text: post.modern, title: "現代語訳", icon: "sparkles")
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 130)

            HStack(spacing: 18) {
                Button {
                    isOkashi.toggle()
                } label: {
                    Label("をかし", systemImage: isOkashi ? "heart.fill" : "heart")
                }
                .buttonStyle(.plain)
                .foregroundStyle(isOkashi ? post.accent : .secondary)
                Label("ことばを残す", systemImage: "bookmark")
                Spacer()
                Image(systemName: "arrow.left.and.right")
                    .font(.caption)
                    .foregroundStyle(post.accent)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 17)
            .padding(.bottom, 15)
        }
        .frame(height: 254)
        .background(.white, in: RoundedRectangle(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).stroke(.black.opacity(0.55), lineWidth: 0.8) }
    }

    private func postPage(text: String, title: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(post.accent)
            Text(text)
                .font(.system(size: 20, design: .serif))
                .foregroundStyle(KobunPalette.ink)
                .lineSpacing(7)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }
}

private struct RubySegmentsView: View {
    let source: String
    let showsModern: Bool

    init(source: String, showsModern: Bool = true) {
        self.source = source
        self.showsModern = showsModern
    }

    private var segments: [ConversionSegment] {
        ConversionEngine.segments(source)
    }

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 58), alignment: .leading)],
            alignment: .leading,
            spacing: 9
        ) {
            ForEach(segments) { segment in
                VStack(alignment: .leading, spacing: 1) {
                    if showsModern {
                        Text(segment.modern)
                            .font(.system(size: 20, design: .serif))
                            .foregroundStyle(KobunPalette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text(segment.ancient)
                        .font(.system(size: 12, design: .serif))
                        .foregroundStyle(KobunPalette.slate)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct ComposerView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @State private var classicalSource = ""
    let onPost: (String, String) -> Void

    private var translation: String { ConversionEngine.convert(draft) }
    private var ancientForDisplay: String {
        if !classicalSource.isEmpty { return classicalSource }
        let reverse = ConversionEngine.convertToAncient(draft)
        return reverse == draft ? "" : reverse
    }
    private let appGroupID = "group.app.Bando.saki.Kobun"

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let scale = min(geometry.size.width / 402, 1.35)
                let safeTop = geometry.safeAreaInsets.top
                let referenceWidth = 402 * scale
                let sideInset = max(0, (geometry.size.width - referenceWidth) / 2)

                ZStack(alignment: .topLeading) {
                    Button("閉じる") { dismiss() }
                        .font(.system(size: 21 * scale, weight: .regular, design: .serif))
                        .foregroundStyle(KobunPalette.wine)
                        .frame(width: 71 * scale, height: 50 * scale)
                        .background(Color(red: 0.85, green: 0.85, blue: 0.85), in: Capsule())
                        .position(x: sideInset + 53 * scale, y: safeTop + 46 * scale)
                        .zIndex(1)

                    Button("投稿") {
                        guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                        let ancient = ancientForDisplay.isEmpty ? draft : ancientForDisplay
                        let modern = ancientForDisplay.isEmpty ? translation : draft
                        onPost(ancient, modern)
                        dismiss()
                    }
                    .font(.system(size: 21 * scale, weight: .regular, design: .serif))
                    .foregroundStyle(KobunPalette.wine)
                    .frame(width: 71 * scale, height: 50 * scale)
                    .background(Color(red: 0.85, green: 0.85, blue: 0.85), in: Capsule())
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)
                    .position(x: sideInset + 347 * scale, y: safeTop + 46 * scale)
                    .zIndex(1)

                    ProfileAvatarView(profile: auth.profile, size: 63 * scale)
                        .frame(width: 63 * scale, height: 63 * scale)
                        .position(x: sideInset + 49 * scale, y: safeTop + 145 * scale)
                        .zIndex(1)

                    ScrollView(showsIndicators: false) {
                        inputArea
                            .frame(width: max(220 * scale, geometry.size.width - (sideInset + 112 * scale)), alignment: .leading)
                            .padding(.bottom, max(120, geometry.size.height * 0.45))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.leading, sideInset + 96 * scale)
                    .padding(.top, safeTop + 120 * scale)
                }
            }
            .background(Color.white.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                UserDefaults(suiteName: appGroupID)?.removeObject(forKey: "lastClassicalCandidate")
            }
            .onChange(of: draft) { _, _ in
                consumeKeyboardCandidate()
                // キーボードExtensionのUserDefaults更新とTextEditorの更新には
                // わずかな時間差があるため、入力反映後にも再確認する。
                DispatchQueue.main.async {
                    consumeKeyboardCandidate()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    consumeKeyboardCandidate()
                }
            }
            .onReceive(Timer.publish(every: 0.2, on: .main, in: .common).autoconnect()) { _ in
                // 候補タップ直後は、TextEditorの更新とExtension側の共有Defaults更新が
                // 別タイミングになるため、画面表示中は古文の受信を再確認する。
                consumeKeyboardCandidate()
            }
        }
    }

    private var inputArea: some View {
        Group {
            if ancientForDisplay.isEmpty {
                ZStack(alignment: .topLeading) {
                    TextEditor(text: $draft)
                        .font(.system(size: 23, design: .serif))
                        .foregroundStyle(Color(red: 0.16, green: 0.16, blue: 0.16))
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 104, maxHeight: 220)

                    if draft.isEmpty {
                        Text("いとをかし、と思うことを…")
                            .font(.system(size: 23, design: .serif))
                            .foregroundStyle(Color(red: 0.84, green: 0.84, blue: 0.84))
                            .padding(.top, 9)
                            .allowsHitTesting(false)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    TextEditor(text: $draft)
                        .font(.system(size: 23, design: .serif))
                        .foregroundStyle(Color(red: 0.16, green: 0.16, blue: 0.16))
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 56, maxHeight: 160)
                    Text(ancientForDisplay)
                        .font(.system(size: 16, design: .serif))
                        .foregroundStyle(Color(red: 0.55, green: 0.55, blue: 0.55))
                        .lineSpacing(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func consumeKeyboardCandidate() {
        if let source = UserDefaults(suiteName: appGroupID)?.string(forKey: "lastClassicalCandidate"), !source.isEmpty {
            classicalSource = source
            UserDefaults(suiteName: appGroupID)?.removeObject(forKey: "lastClassicalCandidate")
            return
        }

        // App Group の共有値が端末側で遅延した場合も、候補として確定した
        // 現代語から古文を復元して、表示と投稿の両方で同じソースを使う。
        let reverse = ConversionEngine.convertToAncient(draft)
        if !draft.isEmpty && reverse != draft {
            classicalSource = reverse
        }
    }
}
