import SwiftUI

/// Large circular voice button with pulsing animation
/// 120pt diameter with microphone icon
struct VoiceButton: View {
    let isActive: Bool
    let action: () -> Void

    @State private var pulseScale: CGFloat = 1.0
    @State private var pulseOpacity: Double = 0.6

    private let buttonSize: CGFloat = 120

    var body: some View {
        ZStack {
            // Outer pulse ring (visible when active)
            if isActive {
                Circle()
                    .fill(Color.hearcraftPrimary.opacity(pulseOpacity * 0.3))
                    .frame(width: buttonSize * pulseScale, height: buttonSize * pulseScale)
                    .onAppear {
                        startPulseAnimation()
                    }

                Circle()
                    .fill(Color.hearcraftPrimary.opacity(pulseOpacity * 0.5))
                    .frame(width: buttonSize * (pulseScale * 0.85), height: buttonSize * (pulseScale * 0.85))
            }

            // Main button
            Button(action: action) {
                ZStack {
                    // Button background
                    Circle()
                        .fill(
                            isActive
                                ? Color.hearcraftPrimary
                                : Color.hearcraftPrimary.opacity(0.9)
                        )
                        .frame(width: buttonSize, height: buttonSize)
                        .shadow(
                            color: Color.hearcraftPrimary.opacity(0.4),
                            radius: isActive ? 20 : 10,
                            y: 4
                        )

                    // Microphone icon
                    Image(systemName: isActive ? "waveform" : "mic.fill")
                        .font(.system(size: 48, weight: .medium))
                        .foregroundColor(.white)
                        .animation(.easeInOut(duration: 0.2), value: isActive)
                }
            }
            .buttonStyle(ScaleButtonStyle())
        }
        .frame(width: buttonSize * 1.5, height: buttonSize * 1.5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isActive ? "Stop listening" : "Start listening")
        .accessibilityHint(isActive ? "Double tap to stop" : "Double tap to start voice input")
        .accessibilityAddTraits(.isButton)
        .onChange(of: isActive) { _, newValue in
            if newValue {
                startPulseAnimation()
            } else {
                resetPulseAnimation()
            }
        }
    }

    private func startPulseAnimation() {
        withAnimation(
            .easeInOut(duration: 1.0)
            .repeatForever(autoreverses: true)
        ) {
            pulseScale = 1.4
            pulseOpacity = 0.2
        }
    }

    private func resetPulseAnimation() {
        withAnimation(.easeOut(duration: 0.3)) {
            pulseScale = 1.0
            pulseOpacity = 0.6
        }
    }
}

/// Custom button style with scale effect on press
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct VoiceButton_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 40) {
            VoiceButton(isActive: false) {}
            VoiceButton(isActive: true) {}
        }
        .padding()
        .background(Color.hearcraftBackground)
    }
}
