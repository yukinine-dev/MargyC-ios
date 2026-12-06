import SwiftUI
import UniformTypeIdentifiers

struct ChatView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var chat: ChatModel
    @Environment(\.palette) private var p

    @State private var input = ""
    @State private var showHistory = false
    @State private var showImporter = false
    @State private var searching = false
    @State private var query = ""
    @State private var hit = 0
    @State private var greetingSeed = Int.random(in: 0..<1000)
    @FocusState private var focused: Bool

    private var messages: [ChatMessage] { chat.current?.messages ?? [] }

    /// Сообщения, где встретился запрос.
    private var matches: [UUID] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard searching, !q.isEmpty else { return [] }
        return messages.filter { $0.text.range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil }.map(\.id)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if searching { searchBar }
                conversation
                composer
            }
            .background(p.bg.ignoresSafeArea())
            .overlay(alignment: .bottomLeading) {
                if store.s.petOn {
                    PetView(typing: chat.streaming)
                        .padding(.leading, 12)
                        .padding(.bottom, 64)
                }
            }
            .navigationTitle(chat.current?.title.isEmpty == false ? chat.current!.title : "MargyC")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(p.card, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { modelMenu }
                ToolbarItem(placement: .topBarTrailing) { moreMenu }
            }
            .sheet(isPresented: $showHistory) { HistoryView() }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.plainText, UTType(filenameExtension: "md") ?? .plainText]) { result in
                importFile(result)
            }
        }
    }

    // MARK: переписка

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if messages.isEmpty {
                    empty
                } else {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(messages) { m in
                            Bubble(message: m, query: searching ? query : "", current: matches.indices.contains(hit) ? matches[hit] == m.id : false)
                                .id(m.id)
                        }
                        if let e = chat.error {
                            Text(e).font(.footnote).foregroundStyle(.red).padding(.horizontal)
                        }
                        Color.clear.frame(height: 1).id("end")
                    }
                    .padding()
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.last?.text) { _, _ in
                if chat.streaming && !searching { proxy.scrollTo("end", anchor: .bottom) }
            }
            .onChange(of: hit) { _, _ in jump(proxy) }
            .onChange(of: query) { _, _ in hit = 0; jump(proxy) }
            .onChange(of: chat.currentID) { _, _ in proxy.scrollTo("end", anchor: .bottom) }
        }
    }

    private func jump(_ proxy: ScrollViewProxy) {
        if matches.indices.contains(hit) { withAnimation { proxy.scrollTo(matches[hit], anchor: .center) } }
    }

    private var empty: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 80)
            ClawdView(height: 72)
            Text(Greeting.text(store.s, seed: greetingSeed) ?? tr("Чем я могу помочь сегодня?", "How can I help you today?"))
                .font(.system(.title2, design: .serif))
                .multilineTextAlignment(.center)
                .foregroundStyle(p.text)
            if store.apiKey.isEmpty {
                Text(tr("Добавь ключ API на вкладке «Моды», чтобы писать Claude.", "Add your API key in the Mods tab to talk to Claude."))
                    .font(.footnote).foregroundStyle(p.secondary).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
    }

    // MARK: ввод

    private var composer: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(alignment: .bottom, spacing: 8) {
                TextField(tr("Напиши сообщение", "Message"), text: $input, axis: .vertical)
                    .lineLimit(1...6)
                    .focused($focused)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(p.card, in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(p.line, lineWidth: 1))
                Button {
                    if chat.streaming { chat.stop() } else { send() }
                } label: {
                    Image(systemName: chat.streaming ? "stop.circle.fill" : "arrow.up.circle.fill").font(.system(size: 34))
                }
                .disabled(!chat.streaming && input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if input.count > 200 {
                Text("\(input.count)").font(.caption2).foregroundStyle(p.secondary).padding(.trailing, 46)
            }
        }
        .padding(.horizontal).padding(.vertical, 8)
        .background(p.bg)
    }

    private func send() {
        chat.send(input, store: store)
        if chat.error == nil { input = "" }
        greetingSeed = Int.random(in: 0..<1000)
    }

    // MARK: меню

    private var modelMenu: some View {
        Menu {
            Picker(tr("Модель", "Model"), selection: $store.s.modelID) {
                ForEach(store.s.memeModels) { m in Text(m.name).tag(m.id) }
                ForEach(RealModel.all) { m in Text(m.name).tag(m.id) }
            }
        } label: {
            HStack(spacing: 4) { Text(store.modelTitle).font(.subheadline); Image(systemName: "chevron.down").font(.caption2) }
        }
    }

    private var moreMenu: some View {
        Menu {
            Button { chat.newChat(); focused = true } label: { Label(tr("Новый чат", "New chat"), systemImage: "square.and.pencil") }
            Button { showHistory = true } label: { Label(tr("История", "History"), systemImage: "clock") }
            if let c = chat.current, !c.messages.isEmpty {
                Button { searching.toggle(); query = ""; hit = 0 } label: { Label(tr("Найти в чате", "Find in chat"), systemImage: "magnifyingglass") }
                ShareLink(item: MarkdownDoc(name: c.title.isEmpty ? "MargyC" : c.title, text: Markdown.export(c)),
                          preview: SharePreview(c.title.isEmpty ? "MargyC" : c.title)) {
                    Label(tr("Скачать диалог (.md)", "Download conversation (.md)"), systemImage: "square.and.arrow.up")
                }
            }
            Button { showImporter = true } label: { Label(tr("Открыть .md", "Open .md"), systemImage: "doc.text") }
        } label: { Image(systemName: "ellipsis.circle") }
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(p.secondary)
            TextField(tr("Найти в чате", "Find in chat"), text: $query)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
            Text(matches.isEmpty ? "0" : "\(hit + 1)/\(matches.count)").font(.caption).foregroundStyle(p.secondary)
            Button { if !matches.isEmpty { hit = (hit - 1 + matches.count) % matches.count } } label: { Image(systemName: "chevron.up") }
            Button { if !matches.isEmpty { hit = (hit + 1) % matches.count } } label: { Image(systemName: "chevron.down") }
            Button { searching = false; query = "" } label: { Image(systemName: "xmark") }
        }
        .padding(.horizontal).padding(.vertical, 8)
        .background(p.card)
    }

    private func importFile(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            chat.error = tr("Не удалось прочитать файл.", "Could not read the file.")
            return
        }
        var conv = Markdown.parse(text, fallbackTitle: url.deletingPathExtension().lastPathComponent)
        conv.model = store.s.modelID
        if conv.messages.isEmpty {
            chat.error = tr("В файле нет сообщений в формате MargyC.", "No MargyC-format messages in the file.")
        } else {
            chat.add(conv)
        }
    }
}

private struct Bubble: View {
    let message: ChatMessage
    let query: String
    let current: Bool
    @Environment(\.palette) private var p

    private var isUser: Bool { message.role == "user" }

    private var attributed: AttributedString {
        var a = (try? AttributedString(markdown: message.text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(message.text)
        let q = query.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            var from = a.startIndex
            while from < a.endIndex, let r = a[from...].range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) {
                a[r].backgroundColor = Color.yellow.opacity(0.6)
                a[r].foregroundColor = .black
                from = r.upperBound
            }
        }
        return a
    }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 40) }
            Text(message.text.isEmpty ? AttributedString("…") : attributed)
                .textSelection(.enabled)
                .foregroundStyle(p.text)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(isUser ? p.card : Color.clear, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(current ? p.accent : .clear, lineWidth: 2))
            if !isUser { Spacer(minLength: 20) }
        }
    }
}

struct HistoryView: View {
    @EnvironmentObject var chat: ChatModel
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(chat.convs.sorted { $0.updated > $1.updated }) { c in
                    Button {
                        chat.open(c.id)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(c.title.isEmpty ? "—" : c.title).foregroundStyle(p.text).lineLimit(1)
                            Text(c.updated.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(p.secondary)
                        }
                    }
                    .listRowBackground(p.card)
                }
                .onDelete { idx in
                    let sorted = chat.convs.sorted { $0.updated > $1.updated }
                    for i in idx { chat.delete(sorted[i].id) }
                }
            }
            .overlay { if chat.convs.isEmpty { Text(tr("Пока пусто", "Nothing yet")).foregroundStyle(p.secondary) } }
            .navigationTitle(tr("История", "History"))
            .navigationBarTitleDisplayMode(.inline)
            .margycScreen(p)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(tr("Готово", "Done")) { dismiss() } } }
        }
    }
}
