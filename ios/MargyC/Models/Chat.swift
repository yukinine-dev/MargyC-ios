import SwiftUI
import UniformTypeIdentifiers

struct ChatMessage: Identifiable, Codable, Equatable {
    var id = UUID()
    var role: String   // user / assistant
    var text: String
    var date = Date()
}

struct Conversation: Identifiable, Codable, Equatable {
    var id = UUID()
    var title = ""
    var model = ""
    var updated = Date()
    var messages: [ChatMessage] = []
}

/// Диалоги и отправка сообщений.
@MainActor
final class ChatModel: ObservableObject {
    @Published var convs: [Conversation] = []
    @Published var currentID: UUID?
    @Published var streaming = false
    @Published var error: String?

    private var task: Task<Void, Never>?
    private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("conversations.json")

    init() {
        if let d = try? Data(contentsOf: file),
           let list = try? JSONDecoder().decode([Conversation].self, from: d) {
            convs = list
        }
        currentID = convs.sorted { $0.updated > $1.updated }.first?.id
    }

    var current: Conversation? { convs.first { $0.id == currentID } }

    func newChat() {
        stop()
        currentID = nil
        error = nil
    }

    func open(_ id: UUID) {
        stop()
        currentID = id
        error = nil
    }

    func delete(_ id: UUID) {
        if currentID == id { stop(); currentID = nil }
        convs.removeAll { $0.id == id }
        save()
    }

    func add(_ c: Conversation) {
        convs.append(c)
        currentID = c.id
        save()
    }

    func stop() {
        task?.cancel()
        task = nil
        streaming = false
        save()
    }

    func send(_ text: String, store: Store) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !streaming else { return }
        guard !store.apiKey.isEmpty else {
            error = tr("Добавь ключ API на вкладке «Моды».", "Add your API key in the Mods tab.")
            return
        }
        error = nil
        let model = store.resolvedModel()
        let system = store.systemPrompt()

        var idx: Int
        if let i = convs.firstIndex(where: { $0.id == currentID }) {
            idx = i
        } else {
            convs.append(Conversation(title: String(clean.prefix(40)), model: store.s.modelID))
            idx = convs.count - 1
            currentID = convs[idx].id
        }
        convs[idx].messages.append(ChatMessage(role: "user", text: clean))
        convs[idx].messages.append(ChatMessage(role: "assistant", text: ""))
        convs[idx].updated = Date()
        let id = convs[idx].id
        store.s.stats.message(model: model.display)

        let history = convs[idx].messages.dropLast().map { (role: $0.role, content: $0.text) }
            .filter { !$0.content.isEmpty }
        streaming = true
        let key = store.apiKey
        task = Task { [weak self] in
            do {
                for try await chunk in ClaudeAPI.stream(key: key, model: model.api, system: system, messages: history) {
                    self?.append(chunk, to: id)
                }
            } catch is CancellationError {
            } catch {
                if !Task.isCancelled { self?.error = error.localizedDescription }
            }
            self?.finish(id)
        }
    }

    private func append(_ chunk: String, to id: UUID) {
        guard let i = convs.firstIndex(where: { $0.id == id }), !convs[i].messages.isEmpty else { return }
        convs[i].messages[convs[i].messages.count - 1].text += chunk
    }

    private func finish(_ id: UUID) {
        if let i = convs.firstIndex(where: { $0.id == id }),
           let last = convs[i].messages.last, last.role == "assistant", last.text.isEmpty {
            convs[i].messages.removeLast() // ответа не было — пустой пузырь не нужен
        }
        streaming = false
        task = nil
        save()
    }

    func save() {
        if let d = try? JSONEncoder().encode(convs) { try? d.write(to: file, options: .atomic) }
    }
}

// MARK: экспорт и импорт .md

enum Markdown {
    private static let userTitle = "### 🧑 " + "You"
    private static let claudeTitle = "### 🤖 Claude"

    static func export(_ c: Conversation) -> String {
        var out = "# \(c.title.isEmpty ? "MargyC" : c.title)\n\n"
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        out += "_\(f.string(from: c.updated)) · \(RealModel.name(c.model))_\n\n"
        for m in c.messages {
            out += (m.role == "user" ? userTitle : claudeTitle) + "\n\n" + m.text + "\n\n"
        }
        return out
    }

    /// Читает .md, сохранённый экспортом, как диалог, который можно продолжить.
    static func parse(_ text: String, fallbackTitle: String) -> Conversation {
        var conv = Conversation(title: fallbackTitle)
        var role: String?
        var buf: [String] = []
        func flush() {
            if let r = role {
                let t = buf.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty { conv.messages.append(ChatMessage(role: r, text: t)) }
            }
            buf = []
        }
        for line in text.components(separatedBy: "\n") {
            if line.hasPrefix("### ") && line.contains("Claude") && !line.contains("You") { flush(); role = "assistant" }
            else if line.hasPrefix("### ") && (line.contains("You") || line.contains("Вы")) { flush(); role = "user" }
            else if role == nil, line.hasPrefix("# ") { conv.title = String(line.dropFirst(2)) }
            else if role != nil { buf.append(line) }
        }
        flush()
        return conv
    }
}

/// Файл .md для «Поделиться».
struct MarkdownDoc: Transferable {
    let name: String
    let text: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .plainText) { doc in
            let safe = doc.name.replacingOccurrences(of: "/", with: "-")
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(safe + ".md")
            try doc.text.write(to: url, atomically: true, encoding: .utf8)
            return SentTransferredFile(url)
        }
    }
}
