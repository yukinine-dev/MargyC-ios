import Foundation
import UIKit

struct PromptPreset: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var text: String
    var builtin = false
}

struct MemeModel: Codable, Identifiable, Equatable {
    var id = "meme-" + UUID().uuidString
    var name: String
    /// Настоящая модель, которая отвечает.
    var base: String
    /// Системный промпт этой модели поверх пресета.
    var prompt: String
}

struct RealModel: Identifiable {
    let id: String
    let name: String

    static let all: [RealModel] = [
        RealModel(id: "claude-opus-5-5", name: "Claude Opus 5.5"),
        RealModel(id: "claude-sonnet-5-5", name: "Claude Sonnet 5.5"),
        RealModel(id: "claude-haiku-5-5", name: "Claude Haiku 5.5"),
    ]

    static func name(_ id: String) -> String { all.first { $0.id == id }?.name ?? id }
}

enum Prompts {
    static let defaultID = "default"
    static let shortID = "short"

    static var builtin: [PromptPreset] {
        [
            PromptPreset(id: defaultID, name: tr("Стандартный", "Default"), text: defaultText(), builtin: true),
            PromptPreset(id: shortID, name: tr("Короткий", "Short"),
                         text: tr("Ты работаешь в MargyC для iOS — неофициальном клиенте Claude. Отвечай по-русски, если не просят иначе.",
                                  "You are running inside MargyC for iOS, an unofficial Claude client."), builtin: true),
        ]
    }

    static func deviceInfo() -> String {
        let d = UIDevice.current
        let lang = Locale.preferredLanguages.first ?? "?"
        return "\(d.model), iOS \(d.systemVersion), \(lang), \(TimeZone.current.identifier)"
    }

    private static func defaultText() -> String {
        if isRussian {
            return """
            Ты работаешь внутри MargyC для iOS — неофициального клиента Claude с модами (автор narezany). \
            Устройство пользователя: \(deviceInfo()). \
            В MargyC есть свои темы и акцентный цвет, шрифт, пресеты системного промпта, мемные модели, \
            питомец Clawd, статистика, поиск по чату, экспорт диалога в .md и мини-игра. \
            Если пользователь просит придумать тему или мемную модель, объясни, как добавить её на вкладке «Моды». \
            Отвечай по-русски, если не просят иначе.
            """
        }
        return """
        You are running inside MargyC for iOS, an unofficial Claude client with mods (author: narezany). \
        The user's device: \(deviceInfo()). \
        MargyC has its own themes and accent colour, fonts, system prompt presets, meme models, a Clawd pet, \
        statistics, in-chat search, .md conversation export and a mini-game. \
        If the user asks for a theme or a meme model, explain how to add it in the Mods tab.
        """
    }
}

enum Greeting {
    private static func phrases(_ bucket: Int) -> [String] {
        if isRussian {
            switch bucket {
            case 0: return ["Доброе утро, {name}", "С добрым утром, {name}", "Утро, {name}. Кофе уже?"]
            case 1: return ["Добрый день, {name}", "Чем займёмся, {name}?", "Привет, {name}"]
            case 2: return ["Добрый вечер, {name}", "Вечер, {name}. О чём поговорим?", "С возвращением, {name}"]
            default: return ["Доброй ночи, {name}", "Не спится, {name}?", "Полуночничаем, {name}?"]
            }
        }
        switch bucket {
        case 0: return ["Good morning, {name}", "Morning, {name}. Coffee yet?"]
        case 1: return ["Good afternoon, {name}", "What shall we do, {name}?"]
        case 2: return ["Good evening, {name}", "Evening, {name}. What's on your mind?"]
        default: return ["Good night, {name}", "Can't sleep, {name}?"]
        }
    }

    /// 0 утро (5–11), 1 день (12–16), 2 вечер (17–22), 3 ночь.
    static func bucket(_ date: Date = Date()) -> Int {
        let h = Calendar.current.component(.hour, from: date)
        return h >= 5 && h < 12 ? 0 : h >= 12 && h < 17 ? 1 : h >= 17 && h < 23 ? 2 : 3
    }

    /// Фраза на сейчас или nil — тогда показываем обычное «Чем я могу помочь сегодня?».
    static func text(_ s: Settings, seed: Int, date: Date = Date()) -> String? {
        let name = s.streamer ? "" : s.userName.trimmingCharacters(in: .whitespaces)
        let b = bucket(date)
        var list: [String] = []
        switch s.greetingMode {
        case "ru":
            list = phrases(b)
        case "custom":
            let keys = [["утро", "morning"], ["день", "day"], ["вечер", "evening"], ["ночь", "night"]]
            var any: [String] = []
            for raw in s.greetingCustom.split(separator: "\n") {
                let line = raw.trimmingCharacters(in: .whitespaces)
                if line.isEmpty { continue }
                if let colon = line.firstIndex(of: ":") {
                    let key = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
                    if let k = keys.firstIndex(where: { $0.contains(key) }) {
                        if k == b { list.append(line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)) }
                        continue
                    }
                }
                any.append(line)
            }
            if list.isEmpty { list = any }
        default:
            return nil
        }
        guard !list.isEmpty else { return nil }
        var out = list[abs(seed) % list.count].replacingOccurrences(of: "{name}", with: name)
        if name.isEmpty { // имени нет — без висящих запятых
            for (a, b) in [(", !", "!"), (", ?", "?"), (", .", ".")] { out = out.replacingOccurrences(of: a, with: b) }
            out = out.replacingOccurrences(of: ",\\s*$", with: "", options: .regularExpression)
        }
        return out.trimmingCharacters(in: .whitespaces)
    }
}
