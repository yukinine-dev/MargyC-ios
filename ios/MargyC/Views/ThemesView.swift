import SwiftUI

struct ThemesView: View {
    @EnvironmentObject var store: Store
    @Environment(\.palette) private var p
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NavigationStack {
            List {
                Section(tr("Оформление", "Appearance")) {
                    Picker(tr("Тема", "Mode"), selection: $store.s.appearance) {
                        Text(tr("Как в системе", "System")).tag("system")
                        Text(tr("Светлая", "Light")).tag("light")
                        Text(tr("Тёмная", "Dark")).tag("dark")
                    }
                    Picker(tr("Шрифт", "Font"), selection: $store.s.fontDesign) {
                        Text(tr("Системный", "System")).tag("default")
                        Text(tr("С засечками", "Serif")).tag("serif")
                        Text(tr("Моноширинный", "Monospaced")).tag("mono")
                        Text(tr("Округлый", "Rounded")).tag("rounded")
                    }
                    Picker(tr("Эффекты", "Effects"), selection: $store.s.effects) {
                        Text(tr("Выкл.", "Off")).tag("off")
                        Text(tr("По сезону", "Seasonal")).tag("auto")
                        Text(tr("Снег", "Snow")).tag("snow")
                        Text(tr("Листья", "Leaves")).tag("leaves")
                        Text(tr("Лепестки", "Petals")).tag("petals")
                        Text(tr("Звёзды", "Stars")).tag("stars")
                    }
                }
                .listRowBackground(p.card)

                Section(tr("Акцентный цвет", "Accent colour")) {
                    Toggle(tr("Свой акцент", "Custom accent"), isOn: $store.s.accentOn)
                    if store.s.accentOn {
                        ColorPicker(tr("Цвет", "Colour"), selection: Binding(
                            get: { Color(argb: store.s.accent) },
                            set: { store.s.accent = $0.argb | 0xFF000000 }), supportsOpacity: false)
                        Button(tr("Оранжевый Claude", "Claude orange")) { store.s.accent = Palette.claudeAccent }
                    }
                }
                .listRowBackground(p.card)

                Section(tr("Галерея тем", "Theme gallery")) {
                    ForEach(ThemePreset.all) { t in
                        Button { store.s.themeID = t.id } label: { row(t) }
                    }
                }
                .listRowBackground(p.card)
            }
            .navigationTitle(tr("Темы", "Themes"))
            .margycScreen(p)
        }
    }

    private func row(_ t: ThemePreset) -> some View {
        let pal = t.palette(dark: scheme == .dark, accentOverride: nil)
        return HStack(spacing: 12) {
            HStack(spacing: 0) {
                pal.bg; pal.card; pal.text; pal.accent
            }
            .frame(width: 88, height: 34)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line))
            VStack(alignment: .leading, spacing: 2) {
                Text(t.name).foregroundStyle(p.text)
                Text(t.about).font(.caption).foregroundStyle(p.secondary).multilineTextAlignment(.leading)
            }
            Spacer()
            if store.s.themeID == t.id { Image(systemName: "checkmark.circle.fill").foregroundStyle(p.accent) }
        }
    }
}
