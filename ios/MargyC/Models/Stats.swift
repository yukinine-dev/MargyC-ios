import Foundation

/// «Claude в цифрах»: считается только на телефоне и никуда не отправляется.
struct StatsData: Codable {
    var total = 0
    var days: [String: Int] = [:]
    var hours: [Int] = Array(repeating: 0, count: 24)
    var models: [String: Int] = [:]
    var since = ""

    static func dayKey(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    mutating func message(model: String, at now: Date = Date()) {
        total += 1
        let day = Self.dayKey(now)
        days[day, default: 0] += 1
        if hours.count < 24 { hours += Array(repeating: 0, count: 24 - hours.count) }
        hours[Calendar.current.component(.hour, from: now)] += 1
        if !model.isEmpty { models[model, default: 0] += 1 }
        if since.isEmpty { since = day }
    }

    struct Summary {
        var total = 0, activeDays = 0, streak = 0, bestDayCount = 0, favouriteCount = 0, topHour = -1
        var bestDay = "", favourite = "", since = ""
        var hours = Array(repeating: 0, count: 24)
    }

    func summary(now: Date = Date()) -> Summary {
        var s = Summary()
        s.total = total
        s.since = since
        for (d, n) in days {
            s.activeDays += 1
            if n > s.bestDayCount || (n == s.bestDayCount && d > s.bestDay) {
                s.bestDayCount = n
                s.bestDay = d
            }
        }
        // серия: дни подряд до сегодня (или до вчера, если сегодня ещё не писал)
        var cal = Calendar.current
        cal.timeZone = .current
        var day = now
        if days[Self.dayKey(day)] == nil, let y = cal.date(byAdding: .day, value: -1, to: day) { day = y }
        while days[Self.dayKey(day)] != nil {
            s.streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        var top = 0
        for i in 0..<min(24, hours.count) {
            s.hours[i] = hours[i]
            if hours[i] > top { top = hours[i]; s.topHour = i }
        }
        for (m, n) in models where n > s.favouriteCount {
            s.favouriteCount = n
            s.favourite = m
        }
        return s
    }

    static func share(_ s: Summary) -> String {
        var t = tr("Мой Claude в цифрах (MargyC):", "My Claude in numbers (MargyC):") + "\n"
        t += tr("Сообщений: ", "Messages: ") + "\(s.total)\n"
        t += tr("Дней с Claude: ", "Days with Claude: ") + "\(s.activeDays)\n"
        t += tr("Серия: ", "Streak: ") + "\(s.streak)" + tr(" дн. подряд", " days in a row") + "\n"
        if !s.favourite.isEmpty { t += tr("Любимая модель: ", "Favourite model: ") + s.favourite + "\n" }
        if s.topHour >= 0 { t += tr("Чаще всего пишу в ", "Most active at ") + "\(s.topHour):00\n" }
        if !s.bestDay.isEmpty {
            t += tr("Рекорд: ", "Record: ") + "\(s.bestDayCount)" + tr(" сообщений за день (", " messages in a day (") + s.bestDay + ")\n"
        }
        return t
    }
}
