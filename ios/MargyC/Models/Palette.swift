import SwiftUI

extension Color {
    init(argb: UInt32) {
        self.init(.sRGB,
                  red: Double((argb >> 16) & 0xFF) / 255,
                  green: Double((argb >> 8) & 0xFF) / 255,
                  blue: Double(argb & 0xFF) / 255,
                  opacity: Double((argb >> 24) & 0xFF) / 255)
    }

    var argb: UInt32 {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (UInt32(a * 255) << 24) | (UInt32(r * 255) << 16) | (UInt32(g * 255) << 8) | UInt32(b * 255)
    }
}

/// Цвета экранов: фон, карточка, текст, второстепенный текст, линии и акцент.
struct Palette {
    var bg: Color, card: Color, text: Color, secondary: Color, line: Color, accent: Color

    static let claudeAccent: UInt32 = 0xFFD97757
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette(bg: .black, card: .gray, text: .white, secondary: .gray, line: .gray, accent: .orange)
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

/// Готовая тема: ряд из десяти цветов от тёмного к светлому для тёмной и светлой темы,
/// как в галерее Android-версии. nil — взять оригинальный ряд Claude.
struct ThemePreset: Identifiable {
    let id: String
    let name: String
    let about: String
    let accent: UInt32?
    let dark: [UInt32]?
    let light: [UInt32]?

    static let claudeDark: [UInt32] = [0xFF0A0A09, 0xFF1F1E1D, 0xFF262624, 0xFF30302E, 0xFF3D3D3A,
                                       0xFF5E5D59, 0xFF9C9A92, 0xFFC2C0B6, 0xFFF0EEE6, 0xFFFFFFFF]
    static let claudeLight: [UInt32] = [0xFF141413, 0xFF1F1E1D, 0xFF3D3D3A, 0xFF73726C, 0xFF9C9A92,
                                        0xFFB8B6AE, 0xFFE8E6DC, 0xFFF0EEE6, 0xFFFAF9F5, 0xFFFFFFFF]

    func palette(dark isDark: Bool, accentOverride: UInt32?) -> Palette {
        let accentColor = accentOverride ?? accent ?? Palette.claudeAccent
        if isDark {
            let r = dark ?? Self.claudeDark
            return Palette(bg: Color(argb: r[1]), card: Color(argb: r[2]), text: Color(argb: r[8]),
                           secondary: Color(argb: r[6]), line: Color(argb: r[4]), accent: Color(argb: accentColor))
        }
        let r = light ?? Self.claudeLight
        return Palette(bg: Color(argb: r[8]), card: Color(argb: r[9]), text: Color(argb: r[1]),
                       secondary: Color(argb: r[3]), line: Color(argb: r[6]), accent: Color(argb: accentColor))
    }

    static let all: [ThemePreset] = [
        ThemePreset(id: "claude", name: "Claude", about: tr("Как в приложении Claude.", "Like the Claude app."),
                    accent: nil, dark: nil, light: nil),
        ThemePreset(id: "amoled", name: "AMOLED", about: tr("Чистый чёрный фон для OLED-экранов. Светлая тема без изменений.", "Pure black for OLED screens. Light theme unchanged."),
                    accent: nil,
                    dark: [0xFF000000, 0xFF000000, 0xFF0E0E0E, 0xFF191919, 0xFF262626, 0xFF4A4A4A, 0xFF8E8E8E, 0xFFBDBDBD, 0xFFF2F2F2, 0xFFFFFFFF],
                    light: nil),
        ThemePreset(id: "catppuccin", name: "Catppuccin", about: tr("Mocha в тёмной теме и Latte в светлой, акцент mauve.", "Mocha dark and Latte light, mauve accent."),
                    accent: 0xFFCBA6F7,
                    dark: [0xFF11111B, 0xFF1E1E2E, 0xFF262637, 0xFF313244, 0xFF45475A, 0xFF6C7086, 0xFF9399B2, 0xFFBAC2DE, 0xFFCDD6F4, 0xFFE8ECFF],
                    light: [0xFF11111B, 0xFF4C4F69, 0xFF5C5F77, 0xFF6C6F85, 0xFF8C8FA1, 0xFF9CA0B0, 0xFFCCD0DA, 0xFFDCE0E8, 0xFFEFF1F5, 0xFFFFFFFF]),
        ThemePreset(id: "nord", name: "Nord", about: tr("Холодные северные цвета, акцент frost.", "Cold arctic colours, frost accent."),
                    accent: 0xFF88C0D0,
                    dark: [0xFF242933, 0xFF2E3440, 0xFF3B4252, 0xFF434C5E, 0xFF4C566A, 0xFF616E88, 0xFF8C97AD, 0xFFD8DEE9, 0xFFECEFF4, 0xFFFFFFFF],
                    light: [0xFF1F232B, 0xFF2E3440, 0xFF3B4252, 0xFF4C566A, 0xFF7B88A1, 0xFF9AA5BA, 0xFFD8DEE9, 0xFFE5E9F0, 0xFFECEFF4, 0xFFF8F9FB]),
        ThemePreset(id: "dracula", name: "Dracula", about: tr("Тёмная фиолетовая классика. Светлая тема без изменений.", "Dark purple classic. Light theme unchanged."),
                    accent: 0xFFBD93F9,
                    dark: [0xFF191A21, 0xFF282A36, 0xFF2F3241, 0xFF383A4A, 0xFF44475A, 0xFF6272A4, 0xFF9AA1C4, 0xFFD6D7EA, 0xFFF8F8F2, 0xFFFFFFFF],
                    light: nil),
        ThemePreset(id: "gruvbox", name: "Gruvbox", about: tr("Тёплые ретро-цвета, акцент оранжевый.", "Warm retro colours, orange accent."),
                    accent: 0xFFFE8019,
                    dark: [0xFF1D2021, 0xFF282828, 0xFF32302F, 0xFF3C3836, 0xFF504945, 0xFF665C54, 0xFFA89984, 0xFFD5C4A1, 0xFFEBDBB2, 0xFFFBF1C7],
                    light: [0xFF1D2021, 0xFF3C3836, 0xFF504945, 0xFF7C6F64, 0xFF928374, 0xFFA89984, 0xFFD5C4A1, 0xFFEBDBB2, 0xFFFBF1C7, 0xFFFFFBEA]),
        ThemePreset(id: "tokyo", name: "Tokyo Night", about: tr("Ночной Токио: тёмно-синий и неон. Светлая — Tokyo Day.", "Night Tokyo: deep blue and neon. Light is Tokyo Day."),
                    accent: 0xFF7AA2F7,
                    dark: [0xFF16161E, 0xFF1A1B26, 0xFF1F2335, 0xFF24283B, 0xFF292E42, 0xFF565F89, 0xFF828BB8, 0xFFA9B1D6, 0xFFC0CAF5, 0xFFE4E8FF],
                    light: [0xFF1A1B26, 0xFF3760BF, 0xFF4C5A8C, 0xFF6172B0, 0xFF8990B3, 0xFFA1A6C5, 0xFFC4C8DA, 0xFFD0D5E3, 0xFFE1E2E7, 0xFFF2F3F7]),
        ThemePreset(id: "sepia", name: tr("Сепия", "Sepia"), about: tr("Тёплая бумага и чернила, мягко для глаз.", "Warm paper and ink, easy on the eyes."),
                    accent: 0xFFB5651D,
                    dark: [0xFF15110C, 0xFF1C1712, 0xFF241E17, 0xFF2E261D, 0xFF3A3025, 0xFF5E5040, 0xFF9C8A72, 0xFFC7B699, 0xFFEADBC3, 0xFFF6EEDF],
                    light: [0xFF1E1912, 0xFF3B3226, 0xFF4F4434, 0xFF75664F, 0xFF9C8B70, 0xFFB3A285, 0xFFDCCDB0, 0xFFE9DDC5, 0xFFF4ECD8, 0xFFFBF6EA]),
    ]
}
