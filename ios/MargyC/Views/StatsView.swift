import SwiftUI
import Charts

struct StatsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.palette) private var p
    @State private var confirmReset = false

    var body: some View {
        let s = store.s.stats.summary()
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        card(tr("Сообщений", "Messages"), "\(s.total)")
                        card(tr("Дней с Claude", "Active days"), "\(s.activeDays)")
                    }
                    HStack(spacing: 12) {
                        card(tr("Серия", "Streak"), "\(s.streak)")
                        card(tr("Рекорд за день", "Best day"), "\(s.bestDayCount)", sub: s.bestDay)
                    }
                    if !s.favourite.isEmpty {
                        card(tr("Любимая модель", "Favourite model"), s.favourite, sub: "\(s.favouriteCount)")
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(tr("По часам", "By hour")).font(.subheadline).foregroundStyle(p.secondary)
                        Chart(0..<24, id: \.self) { h in
                            BarMark(x: .value("h", h), y: .value("n", s.hours[h]))
                                .foregroundStyle(h == s.topHour ? p.accent : p.accent.opacity(0.45))
                        }
                        .chartXAxis { AxisMarks(values: [0, 6, 12, 18, 23]) }
                        .frame(height: 140)
                        if s.topHour >= 0 {
                            Text(tr("Чаще всего ты пишешь в ", "You write most at ") + "\(s.topHour):00")
                                .font(.footnote).foregroundStyle(p.secondary)
                        }
                    }
                    .padding().frame(maxWidth: .infinity, alignment: .leading)
                    .background(p.card, in: RoundedRectangle(cornerRadius: 16))

                    ShareLink(item: StatsData.share(s)) {
                        Label(tr("Поделиться", "Share"), systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    Button(tr("Сбросить", "Reset"), role: .destructive) { confirmReset = true }
                    Text(tr("Всё считается только на телефоне и никуда не отправляется.", "Counted on the phone only, never sent anywhere."))
                        .font(.footnote).foregroundStyle(p.secondary)
                }
                .padding()
            }
            .background(p.bg.ignoresSafeArea())
            .navigationTitle(tr("Claude в цифрах", "Claude in numbers"))
            .toolbarBackground(p.card, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .confirmationDialog(tr("Сбросить статистику?", "Reset statistics?"), isPresented: $confirmReset) {
                Button(tr("Сбросить", "Reset"), role: .destructive) { store.s.stats = StatsData() }
            }
        }
    }

    private func card(_ title: String, _ value: String, sub: String = "") -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(p.secondary)
            Text(value).font(.system(.title, design: .serif).bold()).foregroundStyle(p.text).lineLimit(1).minimumScaleFactor(0.6)
            if !sub.isEmpty { Text(sub).font(.caption2).foregroundStyle(p.secondary) }
        }
        .padding().frame(maxWidth: .infinity, alignment: .leading)
        .background(p.card, in: RoundedRectangle(cornerRadius: 16))
    }
}
