import SwiftUI

/// Экран «Моды»: ключ API, имя и приветствие, системный промпт, мемные модели, питомец, блокировка и об авторе.
struct ModsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.palette) private var p
    @Environment(\.openURL) private var openURL
    @State private var showKey = false
    @State private var editPrompt: PromptPreset?
    @State private var editMeme: MemeModel?

    var body: some View {
        NavigationStack {
            List {
                account
                greeting
                prompt
                memes
                extras
                about
            }
            .navigationTitle(tr("Моды", "Mods"))
            .margycScreen(p)
            .sheet(item: $editPrompt) { preset in
                PromptEditor(preset: preset) { saved in
                    if let i = store.s.customPrompts.firstIndex(where: { $0.id == saved.id }) {
                        store.s.customPrompts[i] = saved
                    } else {
                        store.s.customPrompts.append(saved)
                    }
                    store.s.promptID = saved.id
                }
            }
            .sheet(item: $editMeme) { meme in
                MemeEditor(meme: meme) { saved in
                    if let i = store.s.memeModels.firstIndex(where: { $0.id == saved.id }) {
                        store.s.memeModels[i] = saved
                    } else {
                        store.s.memeModels.append(saved)
                    }
                }
            }
        }
    }

    // MARK: разделы

    private var account: some View {
        Section {
            HStack {
                Group {
                    if showKey { TextField("sk-ant-…", text: $store.apiKey) } else { SecureField("sk-ant-…", text: $store.apiKey) }
                }
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                Button { showKey.toggle() } label: { Image(systemName: showKey ? "eye.slash" : "eye") }.buttonStyle(.plain)
            }
            Link(tr("Получить ключ в консоли Anthropic", "Get a key in the Anthropic Console"),
                 destination: URL(string: "https://console.anthropic.com/settings/keys")!)
        } header: { Text(tr("Ключ API", "API key")) } footer: {
            Text(tr("Ключ хранится в Keychain на этом устройстве и уходит только на api.anthropic.com. Приложение — отдельный клиент, не мод приложения Claude: вход в аккаунт claude.ai на iOS невозможен.",
                    "The key is kept in the Keychain on this device and is sent only to api.anthropic.com. This is a standalone client, not a patch of the Claude app: signing in to claude.ai is not possible on iOS."))
        }
        .listRowBackground(p.card)
    }

    private var greeting: some View {
        Section(tr("Приветствие", "Greeting")) {
            TextField(tr("Твоё имя", "Your name"), text: $store.s.userName)
            Toggle(tr("Режим стримера", "Streamer mode"), isOn: $store.s.streamer)
            Picker(tr("Приветствие", "Greeting"), selection: $store.s.greetingMode) {
                Text(tr("Обычное", "Default")).tag("claude")
                Text(tr("По времени суток", "By time of day")).tag("ru")
                Text(tr("Своё", "Custom")).tag("custom")
            }
            if store.s.greetingMode == "custom" {
                TextEditor(text: $store.s.greetingCustom).frame(minHeight: 110)
                Text(tr("По строке на фразу. С ключом: «утро: Доброе утро, {name}», ключи: утро, день, вечер, ночь. {name} — имя.",
                        "One phrase per line. With a key: “morning: Good morning, {name}”; keys: morning, day, evening, night. {name} is your name."))
                    .font(.caption).foregroundStyle(p.secondary)
            }
        }
        .listRowBackground(p.card)
    }

    private var prompt: some View {
        Section {
            Toggle(tr("Скрытый контекст", "Hidden context"), isOn: $store.s.promptOn)
            if store.s.promptOn {
                Picker(tr("Пресет", "Preset"), selection: $store.s.promptID) {
                    ForEach(store.allPrompts) { Text($0.name).tag($0.id) }
                }
                ForEach(store.s.customPrompts) { cp in
                    Button { editPrompt = cp } label: { Label(cp.name, systemImage: "pencil") }
                }
                .onDelete { idx in
                    let removed = idx.map { store.s.customPrompts[$0].id }
                    store.s.customPrompts.remove(atOffsets: idx)
                    if removed.contains(store.s.promptID) { store.s.promptID = Prompts.defaultID }
                }
                Button { editPrompt = PromptPreset(id: UUID().uuidString, name: "", text: "") } label: {
                    Label(tr("Новый пресет", "New preset"), systemImage: "plus")
                }
                Text(store.selectedPrompt.text).font(.caption).foregroundStyle(p.secondary).lineLimit(6)
            }
        } header: { Text(tr("Системный промпт", "System prompt")) } footer: {
            Text(tr("Уходит с каждым сообщением как system. Стандартный пресет рассказывает Claude о MargyC и устройстве.",
                    "Sent with every message as the system prompt. The default preset tells Claude about MargyC and your device."))
        }
        .listRowBackground(p.card)
    }

    private var memes: some View {
        Section {
            ForEach(store.s.memeModels) { m in
                Button { editMeme = m } label: {
                    VStack(alignment: .leading) {
                        Text(m.name).foregroundStyle(p.text)
                        Text(RealModel.name(m.base)).font(.caption).foregroundStyle(p.secondary)
                    }
                }
            }
            .onDelete { idx in
                let removed = idx.map { store.s.memeModels[$0].id }
                store.s.memeModels.remove(atOffsets: idx)
                if removed.contains(store.s.modelID) { store.s.modelID = RealModel.all[1].id }
            }
            Button { editMeme = MemeModel(name: "", base: RealModel.all[1].id, prompt: "") } label: {
                Label(tr("Добавить модель", "Add a model"), systemImage: "plus")
            }
        } header: { Text(tr("Мемные модели", "Meme models")) } footer: {
            Text(tr("Модель «Fable 6969» в меню выбора — на деле отвечает настоящая модель со своим системным промптом.",
                    "“Fable 6969” in the model picker is really a genuine model answering with its own system prompt."))
        }
        .listRowBackground(p.card)
    }

    private var extras: some View {
        Section(tr("Прочее", "Other")) {
            Toggle(tr("Питомец Clawd в чате", "Clawd pet in chat"), isOn: $store.s.petOn)
            Toggle(tr("Блокировка (Face ID / код)", "App lock (Face ID / passcode)"), isOn: $store.s.lockOn)
        }
        .listRowBackground(p.card)
    }

    /// Раздел об авторе и реквизиты: по NOTICE (GPL-3.0, раздел 7b) их нельзя убирать или менять.
    private var about: some View {
        Group {
            Section(tr("Поддержать автора", "Support the author")) {
                LabeledContent(tr("Банковская карта", "Bank card"), value: "2204 1201 4305 5305")
                    .textSelection(.enabled)
                Button { openURL(URL(string: "https://yoomoney.ru/to/4100118196133693")!) } label: {
                    LabeledContent("YooMoney", value: "yoomoney.ru/to/4100118196133693")
                }
            }
            .listRowBackground(p.card)
            Section {
                Button { openURL(URL(string: "https://t.me/narezany")!) } label: {
                    LabeledContent(tr("Написать автору", "Write to the author"), value: tr("@narezany в Telegram", "@narezany on Telegram"))
                }
                Button { openURL(URL(string: "https://t.me/margyclaude")!) } label: {
                    LabeledContent(tr("Канал", "Channel"), value: "@margyclaude")
                }
            } footer: {
                Text("MargyC iOS 1.3.1 " + tr("от narezany", "by narezany") + "\n"
                     + tr("Свободное ПО под лицензией GPL-3.0", "Free software under GPL-3.0") + "\n"
                     + tr("Неофициальное приложение. Не связано с Anthropic и не одобрено ею. Claude — торговая марка Anthropic.",
                          "Unofficial. Not affiliated with, endorsed by or supported by Anthropic. Claude is a trademark of Anthropic."))
                    .font(.caption)
            }
            .listRowBackground(p.card)
        }
    }
}

struct PromptEditor: View {
    @State var preset: PromptPreset
    let onSave: (PromptPreset) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                TextField(tr("Название", "Name"), text: $preset.name)
                TextEditor(text: $preset.text).frame(minHeight: 220)
            }
            .navigationTitle(tr("Пресет промпта", "Prompt preset"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Отмена", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Сохранить", "Save")) { onSave(preset); dismiss() }
                        .disabled(preset.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

struct MemeEditor: View {
    @State var meme: MemeModel
    let onSave: (MemeModel) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                TextField(tr("Название, например Fable 6969", "Name, e.g. Fable 6969"), text: $meme.name)
                Picker(tr("Отвечает модель", "Answering model"), selection: $meme.base) {
                    ForEach(RealModel.all) { Text($0.name).tag($0.id) }
                }
                Section(tr("Системный промпт модели", "Model system prompt")) {
                    TextEditor(text: $meme.prompt).frame(minHeight: 180)
                }
            }
            .navigationTitle(tr("Мемная модель", "Meme model"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Отмена", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Сохранить", "Save")) { onSave(meme); dismiss() }
                        .disabled(meme.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
