//
//  ContentView.swift
//  Hearcraft
//
//  Created by 傅禹铭 on 2026/2/9.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var apiKeyStore: APIKeyStore

    var body: some View {
        Group {
            if apiKeyStore.isConfigured {
                switch appState.currentMode {
                case .onboarding:
                    OnboardingView()
                case .home:
                    MainTabView()
                case .creating:
                    CreateAssistantView()
                case .runtime:
                    MainTabView()
                }
            } else {
                APIKeySetupView()
            }
        }
        .animation(.easeInOut, value: appState.currentMode)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(AppState())
            .environmentObject(APIKeyStore())
    }
}
