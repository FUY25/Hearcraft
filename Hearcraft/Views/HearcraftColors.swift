import SwiftUI

/// Hearcraft color palette extension
/// Primary: Orange (#FF6B35)
/// Background: Warm off-white (#FFF8F0)
/// Text: Dark brown (#2D1B0E)
/// Secondary: Warm gray (#8B7355)
extension Color {
    /// Primary orange color - #FF6B35
    static let hearcraftPrimary = Color(red: 1.0, green: 0.42, blue: 0.21)

    /// Warm off-white background - #FFF8F0
    static let hearcraftBackground = Color(red: 1.0, green: 0.97, blue: 0.94)

    /// Dark brown text color - #2D1B0E
    static let hearcraftText = Color(red: 0.18, green: 0.11, blue: 0.05)

    /// Warm gray secondary color - #8B7355
    static let hearcraftSecondary = Color(red: 0.55, green: 0.45, blue: 0.33)
}

/// Color scheme for light and dark mode support
struct HearcraftColorScheme {
    let primary: Color
    let background: Color
    let text: Color
    let secondary: Color

    static let light = HearcraftColorScheme(
        primary: .hearcraftPrimary,
        background: .hearcraftBackground,
        text: .hearcraftText,
        secondary: .hearcraftSecondary
    )

    // Dark mode colors (inverted for better contrast)
    static let dark = HearcraftColorScheme(
        primary: Color(red: 1.0, green: 0.5, blue: 0.3),
        background: Color(red: 0.12, green: 0.09, blue: 0.06),
        text: Color(red: 0.95, green: 0.92, blue: 0.88),
        secondary: Color(red: 0.7, green: 0.6, blue: 0.5)
    )
}

struct HearcraftColors_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            HStack(spacing: 20) {
                ColorSwatch(color: .hearcraftPrimary, name: "Primary")
                ColorSwatch(color: .hearcraftBackground, name: "Background")
            }
            HStack(spacing: 20) {
                ColorSwatch(color: .hearcraftText, name: "Text")
                ColorSwatch(color: .hearcraftSecondary, name: "Secondary")
            }
        }
        .padding()
        .background(Color.gray.opacity(0.2))
    }
}

struct ColorSwatch: View {
    let color: Color
    let name: String

    var body: some View {
        VStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(color)
                .frame(width: 80, height: 80)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                )
            Text(name)
                .font(.caption)
        }
    }
}
