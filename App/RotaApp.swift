//
//  RotaApp.swift
//  Rota for iOS
//

import SwiftUI

@main
struct RotaApp: App {

    @StateObject private var model = PlayerModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .onAppear { model.start() }
                .preferredColorScheme(.dark)
        }
    }
}
