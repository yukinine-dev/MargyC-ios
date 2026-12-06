import Foundation

/// Русский для русского, белорусского и казахского интерфейса, иначе английский.
let isRussian: Bool = {
    let lang = Locale.preferredLanguages.first ?? "en"
    return ["ru", "be", "kk"].contains { lang.hasPrefix($0) }
}()

func tr(_ ru: String, _ en: String) -> String { isRussian ? ru : en }
