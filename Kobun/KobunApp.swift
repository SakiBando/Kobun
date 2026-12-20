//
//  KobunApp.swift
//  Kobun
//
//  Created by Saki on 2026/11/08.
//

import SwiftUI
import FirebaseCore

@main
struct KobunApp: App {
    @StateObject private var auth = AuthViewModel()

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            AuthRootView()
                .environmentObject(auth)
        }
    }
}
