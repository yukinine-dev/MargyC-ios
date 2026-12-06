import SwiftUI

struct Settings: Codable {
    var accentOn = false
    var accent: UInt32 = Palette.claudeAccent
    var themeID = "claude"
    var appearance = "system"     // system / light / dark
    var fontDesign = "default"    // default / serif / mono / rounded
    var effects = "auto"          // off / auto / snow / leaves / petals / stars

    var userName = ""
    var streamer = false
    var greetingMode = "claude"   // claude / ru / custom
    var greetingCustom = ""

    var promptOn = true
    var promptID = Prompts.defaultID
    var customPrompts: [PromptPreset] = []

    var memeModels: [MemeModel] = [
        MemeModel(name: "Fable 6969", base: "claude-sonnet-5-5",
                  prompt: "Ты Fable 6969, самая мощная и самая смешная модель в мире. Отвечай по делу, но с юмором.")
    ]
    var modelID = "claude-sonnet-5-5"

    var petOn = true
    var lockOn = false
    var gameBest = 0
    var stats = StatsData()
}

/// Настройки приложения. Хранятся в UserDefaults одним JSON; ключ API — в Keychain.
@MainActor
final class Store: ObservableObject {
    private static let key = "margyc.settings"

    @Published var s: Settings { didSet { save() } }
    @Published var apiKey: String { didSet { Keychain.set(apiKey, for: "api-key") } }

    init() {
        s = Store.load()
        apiKey = Keychain.get("api-key") ?? ""
    }

    // MARK: хранение

    private static func load() -> Settings {
        guard let data = UserDefaults.standard.data(forKey: key),
              let stored = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let defData = try? JSONEncoder().encode(Settings()),
              let defaults = (try? JSONSerialization.jsonObject(with: defData)) as? [String: Any]
        else { return Settings() }
        // новые поля берут значения по умолчанию, старые настройки не теряются
        let merged = defaults.merging(stored) { _, stored in stored }
        guard let d = try? JSONSerialization.data(withJSONObject: merged),
              let value = try? JSONDecoder().decode(Settings.self, from: d)
        else { return Settings() }
        return value
    }

    private func save() {
        if let d = try? JSONEncoder().encode(s) { UserDefaults.standard.set(d, forKey: Store.key) }
    }

    // MARK: тема

    var scheme: ColorScheme? {
        switch s.appearance {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    var preset: ThemePreset { ThemePreset.all.first { $0.id == s.themeID } ?? ThemePreset.all[0] }

    func palette(dark: Bool) -> Palette {
        preset.palette(dark: dark, accentOverride: s.accentOn ? s.accent : nil)
    }

    var fontDesign: Font.Design {
        switch s.fontDesign {
        case "serif": return .serif
        case "mono": return .monospaced
        case "rounded": return .rounded
        default: return .default
        }
    }

    // MARK: модели и промпт

    var allPrompts: [PromptPreset] { Prompts.builtin + s.customPrompts }

    var selectedPrompt: PromptPreset { allPrompts.first { $0.id == s.promptID } ?? Prompts.builtin[0] }

    func meme(_ id: String) -> MemeModel? { s.memeModels.first { $0.id == id } }

    /// Модель для запроса: настоящий id и её название для статистики.
    func resolvedModel() -> (api: String, display: String, prompt: String?) {
        if let m = meme(s.modelID) { return (m.base, m.name, m.prompt) }
        return (s.modelID, RealModel.name(s.modelID), nil)
    }

    var modelTitle: String { meme(s.modelID)?.name ?? RealModel.name(s.modelID) }

    /// Скрытый контекст, который уходит с каждым сообщением.
    func systemPrompt() -> String {
        var parts: [String] = []
        if s.promptOn { parts.append(selectedPrompt.text) }
        if let m = resolvedModel().prompt, !m.trimmingCharacters(in: .whitespaces).isEmpty { parts.append(m) }
        return parts.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: "\n\n")
    }

    func displayName() -> String {
        if s.streamer { return "" }
        return s.userName
    }
}
