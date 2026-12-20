//
//  ContentView.swift
//  Kobun
//
//  Created by Saki on 2026/11/08.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("古文を打つと、現代語に。")
                        .font(.system(size: 30, weight: .bold, design: .serif))
                        .foregroundStyle(Color(red: 0.30, green: 0.20, blue: 0.13))
                    Text("かなを入力して「変換」を押すと、古語辞書を使って現代語の候補に置き換えます。")
                        .font(.body).foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 12) {
                        Label("キーボードを有効にする", systemImage: "1.circle.fill")
                            .font(.headline)
                        Text("設定 → 一般 → キーボード → キーボード → 新しいキーボードを追加 → 古文かな")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Label("入力中に切り替える", systemImage: "2.circle.fill")
                            .font(.headline)
                        Text("地球儀キーを長押しして「古文かな」を選びます。変換候補をタップすると入力欄に反映されます。初回はキーボード一覧で追加後、古文かなを選択してください。")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 16))
                    VStack(alignment: .leading, spacing: 8) {
                        Text("変換例").font(.headline)
                        Text("いとをかし　→　とても趣がある")
                        Text("ありがたし　→　めったにない")
                        Text("けり　→　た（過去・詠嘆）")
                    }
                    .font(.subheadline).padding(.horizontal, 4)
                    Spacer(minLength: 12)
                    Text("辞書は現在の試作版です。文脈によって訳が変わる語は、候補を確認してから入力してください。")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(24)
            }
            .background(Color(red: 0.96, green: 0.94, blue: 0.89).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .principal) { Text("古文かな").font(.headline) } }
        }
    }
}


