import SwiftUI
import LocalAuthentication

/// Блокировка по Face ID / Touch ID / коду; в переключателе приложений содержимое скрыто.
struct LockGate: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var phase
    @State private var unlocked = false
    @State private var failed = false

    var body: some View {
        ZStack {
            ThemeHost()
            if store.s.lockOn && (!unlocked || phase != .active) {
                Rectangle().fill(.regularMaterial).ignoresSafeArea()
                VStack(spacing: 16) {
                    ClawdView(height: 64)
                    Text("MargyC").font(.title2.bold())
                    if unlocked == false {
                        Button(tr("Разблокировать", "Unlock")) { authenticate() }
                            .buttonStyle(.borderedProminent)
                        if failed { Text(tr("Не удалось разблокировать", "Could not unlock")).font(.footnote).foregroundStyle(.secondary) }
                    }
                }
            }
        }
        .onChange(of: phase) { _, new in
            if new == .background && store.s.lockOn { unlocked = false }
            if new == .active && store.s.lockOn && !unlocked { authenticate() }
        }
        .onAppear { if store.s.lockOn { authenticate() } else { unlocked = true } }
        .onChange(of: store.s.lockOn) { _, on in unlocked = !on }
    }

    private func authenticate() {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: &err) else {
            unlocked = true // на устройстве нет ни кода, ни биометрии — запирать нечем
            return
        }
        ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: tr("Открыть MargyC", "Open MargyC")) { ok, _ in
            DispatchQueue.main.async { unlocked = ok; failed = !ok }
        }
    }
}

/// Применяет внешний вид и вычисляет палитру: схему нужно прочитать уже внутри preferredColorScheme.
struct ThemeHost: View {
    @EnvironmentObject var store: Store

    var body: some View {
        PaletteInjector()
            .preferredColorScheme(store.scheme)
    }
}

private struct PaletteInjector: View {
    @EnvironmentObject var store: Store
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = store.palette(dark: scheme == .dark)
        ZStack {
            RootTabs()
            if let kind = SeasonalOverlay.resolve(store.s.effects) { SeasonalOverlay(kind: kind) }
        }
        .environment(\.palette, p)
        .tint(p.accent)
        .fontDesign(store.fontDesign)
    }
}

struct RootTabs: View {
    @Environment(\.palette) private var p

    var body: some View {
        TabView {
            WebTab().tabItem { Label("Claude", systemImage: "sparkles") }
            ChatView().tabItem { Label("API", systemImage: "bubble.left.and.bubble.right") }
            ThemesView().tabItem { Label(tr("Темы", "Themes"), systemImage: "paintpalette") }
            StatsView().tabItem { Label(tr("Цифры", "Stats"), systemImage: "chart.bar") }
            GameView().tabItem { Label(tr("Игра", "Game"), systemImage: "gamecontroller") }
            ModsView().tabItem { Label(tr("Моды", "Mods"), systemImage: "puzzlepiece.extension") }
        }
        .toolbarBackground(p.card, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

/// Общий фон и оформление экранов-списков.
extension View {
    func margycScreen(_ p: Palette) -> some View {
        self.scrollContentBackground(.hidden)
            .background(p.bg.ignoresSafeArea())
            .toolbarBackground(p.card, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }
}
