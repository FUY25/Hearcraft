//
//  HearchraftApp.swift
//  Hearcraft
//
//  Created for iOS 17+
//

import SwiftUI

@main
struct HearcraftApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var apiKeyStore = APIKeyStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(apiKeyStore)
        }
    }
}
