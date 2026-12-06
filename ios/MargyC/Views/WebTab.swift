import SwiftUI
import WebKit

/// claude.ai во встроенном браузере: вход и чаты по твоей подписке, поверх — моды (тема, шрифт, питомец, счётчик).
struct WebTab: View {
    @EnvironmentObject var store: Store
    @Environment(\.palette) private var p
    @Environment(\.colorScheme) private var scheme
    @StateObject private var control = WebControl()

    var body: some View {
        NavigationStack {
            ClaudeWebView(css: css(), control: control, onMessage: { store.s.stats.message(model: "Claude") })
                .overlay(alignment: .bottomLeading) {
                    if store.s.petOn { PetView(typing: false).padding(.leading, 12).padding(.bottom, 70) }
                }
                .navigationTitle("Claude")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(p.card, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { control.view?.goBack() } label: { Image(systemName: "chevron.left") }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { control.view?.reload() } label: { Image(systemName: "arrow.clockwise") }
                    }
                }
        }
    }

    // MARK: CSS темы

    /// CSS-переменные claude.ai. Имена (--bg-000…, --text-000…, --border-…, --accent-…) взяты по памяти и
    /// могут поменяться вместе с сайтом; тема «Claude» без своего акцента сайт не трогает.
    private func css() -> String {
        let dark = scheme == .dark
        let preset = store.preset
        let custom = store.s.accentOn
        var out = ""
        if preset.id != "claude" || custom {
            let r = dark ? (preset.dark ?? ThemePreset.claudeDark) : (preset.light ?? ThemePreset.claudeLight)
            let accent = custom ? store.s.accent : (preset.accent ?? Palette.claudeAccent)
            let bg = dark ? r[1] : r[8], card = dark ? r[2] : r[9], text = dark ? r[8] : r[1]
            let sec = dark ? r[6] : r[3], line = dark ? r[4] : r[6], raised = dark ? r[3] : r[7]
            out += """
            :root, [data-theme], [data-mode] {
              --bg-000: \(hsl(card)); --bg-100: \(hsl(bg)); --bg-200: \(hsl(raised)); --bg-300: \(hsl(line)); --bg-400: \(hsl(line)); --bg-500: \(hsl(line));
              --text-000: \(hsl(text)); --text-100: \(hsl(text)); --text-200: \(hsl(sec)); --text-300: \(hsl(sec)); --text-400: \(hsl(sec)); --text-500: \(hsl(sec));
              --border-100: \(hsl(line)); --border-200: \(hsl(line)); --border-300: \(hsl(line)); --border-400: \(hsl(line));
              --accent-brand: \(hsl(accent)); --accent-main-000: \(hsl(accent)); --accent-main-100: \(hsl(accent)); --accent-main-200: \(hsl(accent));
            }
            body { background-color: hsl(\(hsl(bg))) !important; }

            """
        }
        switch store.s.fontDesign {
        case "serif": out += "body, body * { font-family: Georgia, 'Times New Roman', serif !important; }\n"
        case "mono": out += "body, body * { font-family: ui-monospace, Menlo, monospace !important; }\n"
        case "rounded": out += "body, body * { font-family: ui-rounded, 'SF Pro Rounded', system-ui !important; }\n"
        default: break
        }
        return out
    }

    /// «H S% L%» — формат переменных claude.ai (их используют как hsl(var(--x))).
    private func hsl(_ argb: UInt32) -> String {
        let r = Double((argb >> 16) & 0xFF) / 255, g = Double((argb >> 8) & 0xFF) / 255, b = Double(argb & 0xFF) / 255
        let mx = max(r, g, b), mn = min(r, g, b), l = (mx + mn) / 2, d = mx - mn
        var h = 0.0, s = 0.0
        if d > 0 {
            s = d / (1 - abs(2 * l - 1))
            if mx == r { h = ((g - b) / d).truncatingRemainder(dividingBy: 6) } else if mx == g { h = (b - r) / d + 2 } else { h = (r - g) / d + 4 }
            h *= 60
            if h < 0 { h += 360 }
        }
        return String(format: "%.0f %.1f%% %.1f%%", h, s * 100, l * 100)
    }
}

final class WebControl: ObservableObject {
    weak var view: WKWebView?
}

struct ClaudeWebView: UIViewRepresentable {
    let css: String
    let control: WebControl
    let onMessage: () -> Void

    private static let script = """
    (function(){
      if (window.__margyc) return; window.__margyc = true;
      var st = document.createElement('style'); st.id = 'margyc-style';
      function put(){ (document.head || document.documentElement).appendChild(st); }
      put(); document.addEventListener('DOMContentLoaded', put);
      window.__margycCSS = function(c){ st.textContent = c; };
      var of = window.fetch;
      window.fetch = function(i, init){
        try {
          var u = typeof i === 'string' ? i : ((i && i.url) || '');
          var m = (init && init.method) || (i && i.method) || 'GET';
          if (m.toUpperCase() === 'POST' && /\\/completion(\\?|$)/.test(u)) window.webkit.messageHandlers.margyc.postMessage('message');
        } catch (e) {}
        return of.apply(this, arguments);
      };
    })();
    """

    func makeCoordinator() -> Coordinator { Coordinator(onMessage: onMessage) }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()                       // вход сохраняется между запусками
        cfg.applicationNameForUserAgent = "Version/17.0 Mobile/15E148 Safari/604.1"
        cfg.userContentController.add(context.coordinator, name: "margyc")
        cfg.userContentController.addUserScript(WKUserScript(source: Self.script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let v = WKWebView(frame: .zero, configuration: cfg)
        v.allowsBackForwardNavigationGestures = true
        v.navigationDelegate = context.coordinator
        v.isOpaque = false
        v.backgroundColor = .clear
        context.coordinator.css = css
        control.view = v
        v.load(URLRequest(url: URL(string: "https://claude.ai")!))
        return v
    }

    func updateUIView(_ v: WKWebView, context: Context) {
        context.coordinator.onMessage = onMessage
        context.coordinator.css = css
        context.coordinator.apply(to: v)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var onMessage: () -> Void
        var css = ""
        private var last = Date.distantPast

        init(onMessage: @escaping () -> Void) { self.onMessage = onMessage }

        func apply(to v: WKWebView) {
            let data = (try? JSONEncoder().encode(css)).flatMap { String(data: $0, encoding: .utf8) } ?? "\"\""
            v.evaluateJavaScript("window.__margycCSS && window.__margycCSS(\(data));")
        }

        func webView(_ v: WKWebView, didFinish navigation: WKNavigation!) { apply(to: v) }

        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            // один запрос — одно сообщение: копии в течение пары секунд не считаем
            guard Date().timeIntervalSince(last) > 2.5 else { return }
            last = Date()
            DispatchQueue.main.async { self.onMessage() }
        }
    }
}
