import SwiftUI

enum AppRole: String, CaseIterable, Identifiable {
    case friend = "Friend"
    case travel = "Travel Buddy"
    case coach = "English Coach"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .friend:
            "轻松聊天，像朋友一样接住你的表达。"
        case .travel:
            "聊旅行计划、酒店、餐厅、问路和长假。"
        case .coach:
            "更清楚地提示怎么说更自然。"
        }
    }

    var color: Color {
        switch self {
        case .friend:
            Color(red: 0.44, green: 0.58, blue: 0.50)
        case .travel:
            Color(red: 0.95, green: 0.75, blue: 0.35)
        case .coach:
            Color(red: 0.34, green: 0.48, blue: 0.66)
        }
    }
}

enum Screen {
    case home
    case chat
    case settings
}

struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isMe: Bool
    var actionTitle: String?
}

struct ContentView: View {
    @State private var screen: Screen = .home
    @State private var selectedRole: AppRole = .friend
    @State private var autoStartRecording = false
    
    @AppStorage("openai_api_key") private var apiKey = ""
    @AppStorage("openai_model") private var model = "gpt-4o-mini"
    @AppStorage("speech_locale") private var speechLocale = "en-US"
    @AppStorage("api_provider") private var provider = "openai"
    @AppStorage("voice_character") private var voiceCharacter = "Ava"

    var body: some View {
        ZStack {
            AppPalette.paper.ignoresSafeArea()

            switch screen {
            case .home:
                HomeView(
                    selectedRole: $selectedRole,
                    voiceCharacter: $voiceCharacter,
                    onSettings: { screen = .settings },
                    startChat: { startRecording in
                        autoStartRecording = startRecording
                        screen = .chat
                    }
                )
            case .chat:
                ChatView(
                    role: selectedRole,
                    apiKey: apiKey,
                    model: model,
                    provider: provider,
                    speechLocale: speechLocale,
                    voiceCharacter: voiceCharacter,
                    autoStartRecording: autoStartRecording,
                    back: {
                        screen = .home
                    }
                )
            case .settings:
                SettingsView(
                    apiKey: $apiKey,
                    model: $model,
                    speechLocale: $speechLocale,
                    provider: $provider,
                    back: { screen = .home }
                )
            }
        }
        .animation(.snappy(duration: 0.28), value: screen)
    }
}

struct HomeView: View {
    @Binding var selectedRole: AppRole
    @Binding var voiceCharacter: String
    let onSettings: () -> Void
    let startChat: (Bool) -> Void

    var body: some View {
        VStack(spacing: 24) {
            // Top Bar
            HStack {
                Button {
                    voiceCharacter = (voiceCharacter == "Ava") ? "Aidan" : "Ava"
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(voiceCharacter == "Ava" ? AppPalette.coral : AppPalette.sageDark)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(voiceCharacter)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(AppPalette.ink)
                            Text(voiceCharacter == "Ava" ? "Ava 🇺🇸 (Female)" : "Aidan 🇬🇧 (Male)")
                                .font(.caption2)
                                .foregroundStyle(AppPalette.muted)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.8))
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.04), radius: 5, y: 2)
                }
                .buttonStyle(.plain)

                Spacer()

                Button(action: onSettings) {
                    Image(systemName: "key.fill")
                }
                .buttonStyle(CircleIconButtonStyle())
            }

            Spacer()

            // Giant Mic Button
            Button {
                startChat(true)
            } label: {
                ZStack {
                    Circle()
                        .fill(AppPalette.mint)
                        .frame(width: 230, height: 230)
                    Circle()
                        .fill(AppPalette.sun.opacity(0.3))
                        .frame(width: 160, height: 160)
                    Circle()
                        .fill(AppPalette.sageDark)
                        .frame(width: 110, height: 110)
                        .shadow(color: AppPalette.sageDark.opacity(0.32), radius: 22, y: 15)
                    Image(systemName: "mic.fill")
                        .font(.system(size: 38, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            // Bottom Role Selector
            VStack(spacing: 8) {
                Text("选择角色开启新对话")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppPalette.muted)
                    .textCase(.uppercase)
                
                HStack(spacing: 8) {
                    ForEach(AppRole.allCases) { role in
                        Button {
                            selectedRole = role
                            startChat(false)
                        } label: {
                            Text(role.rawValue)
                                .font(.subheadline.weight(.bold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .foregroundStyle(role == selectedRole ? .white : AppPalette.muted)
                                .background(role == selectedRole ? AppPalette.sageDark : Color.white)
                                .clipShape(Capsule())
                                .shadow(color: .black.opacity(role == selectedRole ? 0.05 : 0), radius: 5, y: 2)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(6)
                .background(Color.black.opacity(0.04))
                .clipShape(Capsule())
            }
            .padding(.bottom, 20)
        }
        .padding(24)
        .background(
            LinearGradient(
                colors: [AppPalette.mint.opacity(0.7), AppPalette.paper],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
        )
    }
}

struct ChatView: View {
    let role: AppRole
    let apiKey: String
    let model: String
    let provider: String
    let speechLocale: String
    let voiceCharacter: String
    let autoStartRecording: Bool
    let back: () -> Void

    @StateObject private var speechRecognizer = SpeechRecognizer()
    @StateObject private var speaker = SpeechSpeaker()
    @State private var messages: [ChatMessage] = []
    @State private var isSending = false
    @State private var errorMessage: String?
    @State private var inputText: String = ""

    var body: some View {
        VStack(spacing: 14) {
            // Header Top Bar
            HStack {
                Button(action: {
                    speaker.stop()
                    speechRecognizer.stop()
                    back()
                }) {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(CircleIconButtonStyle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(role.rawValue)
                        .font(.headline)
                        .foregroundStyle(AppPalette.ink)
                    Text("Partner: \(voiceCharacter)")
                        .font(.caption2)
                        .foregroundStyle(AppPalette.muted)
                }
                
                Spacer()
                
                Button("Clear") {
                    clearChat()
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .foregroundStyle(AppPalette.coral)
                .background(.white)
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.04), radius: 5, y: 2)
            }

            // Chat Bubble Scroll Area
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(messages) { message in
                            ChatBubble(text: message.text, isMe: message.isMe, actionTitle: message.actionTitle) {
                                if !message.isMe {
                                    Task {
                                        let voiceVoice = (voiceCharacter == "Aidan") ? "onyx" : "nova"
                                        await speaker.speak(message.text, apiKey: apiKey, voice: voiceVoice, useOpenAITTS: provider == "openai")
                                    }
                                }
                            }
                            .id(message.id)
                        }

                        if isSending {
                            ChatBubble(text: "Thinking...", isMe: false)
                                .id("thinking")
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onChange(of: messages) { _ in
                    scrollToBottom(proxy: proxy)
                }
                .onChange(of: isSending) { _ in
                    scrollToBottom(proxy: proxy)
                }
            }

            // Error Message (if any)
            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(AppPalette.coral)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            // Bottom Input Bar
            HStack(spacing: 10) {
                // Mic Button
                Button {
                    Task {
                        await toggleRecording()
                    }
                } label: {
                    Image(systemName: speechRecognizer.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(speechRecognizer.isRecording ? AppPalette.coral : AppPalette.sageDark)
                        .clipShape(Circle())
                }
                .disabled(isSending)
                .buttonStyle(.plain)

                // Text Input Box (对话框)
                HStack(spacing: 8) {
                    TextField(speechRecognizer.isRecording ? "Listening..." : "Type or speak...", text: $inputText, axis: .vertical)
                        .font(.subheadline)
                        .lineLimit(1...5)
                        .submitLabel(.send)
                        .onSubmit {
                            if !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Task {
                                    await sendMessage()
                                }
                            }
                        }

                    if !inputText.isEmpty {
                        Button {
                            inputText = ""
                            speechRecognizer.transcript = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(AppPalette.muted)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(AppPalette.paper)
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(AppPalette.line, lineWidth: 1)
                )

                // Send Button (单独的按钮)
                Button {
                    Task {
                        await sendMessage()
                    }
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending ? AppPalette.muted : AppPalette.sageDark)
                        .clipShape(Circle())
                }
                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                .buttonStyle(.plain)
            }
            .padding(8)
            .background(.white.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .shadow(color: .black.opacity(0.08), radius: 20, y: 8)
        }
        .padding(24)
        .background(
            LinearGradient(
                colors: [AppPalette.mint.opacity(0.7), AppPalette.paper],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
        )
        .onAppear {
            initializeChat()
            if autoStartRecording {
                Task {
                    try? await Task.sleep(nanoseconds: 400_000_000)
                    await toggleRecording()
                }
            }
        }
        .onChange(of: speechRecognizer.transcript) { newValue in
            if speechRecognizer.isRecording {
                inputText = newValue
            }
        }
    }

    private func initializeChat() {
        if messages.isEmpty {
            let greeting = role == .travel
                ? "What kind of trip are you thinking about for your next holiday?"
                : role == .coach
                ? "Hello! Let's practice English. I'll correct your mistakes gently. What would you like to talk about?"
                : "Hi there! Let's chat. How's your day going?"
            messages.append(ChatMessage(text: greeting, isMe: false))
        }
    }

    private func clearChat() {
        messages.removeAll()
        speaker.stop()
        speechRecognizer.stop()
        inputText = ""
        initializeChat()
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        withAnimation {
            if isSending {
                proxy.scrollTo("thinking", anchor: .bottom)
            } else if let lastMessage = messages.last {
                proxy.scrollTo(lastMessage.id, anchor: .bottom)
            }
        }
    }

    private func toggleRecording() async {
        errorMessage = nil

        if speechRecognizer.isRecording {
            speechRecognizer.stop()
            return
        }

        speaker.stop()
        inputText = ""
        speechRecognizer.transcript = ""
        await speechRecognizer.start(localeIdentifier: speechLocale)
    }

    private func sendMessage() async {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        inputText = ""
        speechRecognizer.transcript = ""

        await send(text)
    }

    private func send(_ text: String) async {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Please add your API key in settings."
            return
        }

        let userMessage = ChatMessage(text: text, isMe: true)
        messages.append(userMessage)
        isSending = true

        do {
            let reply = try await OpenAIClient(apiKey: apiKey, model: model, provider: provider)
                .send(userText: text, role: role, history: messages)
            
            messages.append(ChatMessage(text: reply, isMe: false))
            
            // Auto voice readout
            let voiceVoice = (voiceCharacter == "Aidan") ? "onyx" : "nova"
            await speaker.speak(reply, apiKey: apiKey, voice: voiceVoice, useOpenAITTS: provider == "openai")
        } catch {
            errorMessage = error.localizedDescription
        }

        isSending = false
    }
}

struct SettingsView: View {
    @Binding var apiKey: String
    @Binding var model: String
    @Binding var speechLocale: String
    @Binding var provider: String
    let back: () -> Void
    @State private var showKey = false
    @State private var selectedModelOption: String = ""

    private let openAIModels = ["gpt-4o-mini", "gpt-4o", "gpt-4-turbo", "gpt-3.5-turbo", "custom"]
    private let openRouterModels = [
        "openai/gpt-4o-mini",
        "openai/gpt-4o",
        "meta-llama/llama-3-8b-instruct:free",
        "google/gemini-flash-1.5",
        "anthropic/claude-3.5-sonnet",
        "deepseek/deepseek-chat",
        "custom"
    ]

    private var currentPredefinedModels: [String] {
        provider == "openrouter" ? openRouterModels : openAIModels
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            TopBar(title: "API 设置", back: back)

            VStack(alignment: .leading, spacing: 12) {
                LabelText("Provider")
                Picker("Provider", selection: $provider) {
                    Text("OpenAI").tag("openai")
                    Text("OpenRouter").tag("openrouter")
                }
                .pickerStyle(.segmented)
            }
            .padding(18)
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 22))

            VStack(alignment: .leading, spacing: 12) {
                LabelText(provider == "openrouter" ? "OpenRouter API Key" : "OpenAI API Key")
                Group {
                    if showKey {
                        TextField("sk-...", text: $apiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        SecureField("sk-...", text: $apiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }
                .font(.callout)
                .padding(14)
                .background(AppPalette.paper)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Toggle("Show key", isOn: $showKey)
                    .font(.subheadline)
            }
            .padding(18)
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .shadow(color: .black.opacity(0.06), radius: 18, y: 8)

            VStack(alignment: .leading, spacing: 12) {
                LabelText("Model")
                
                Picker("Model Selection", selection: $selectedModelOption) {
                    ForEach(currentPredefinedModels, id: \.self) { option in
                        Text(option == "custom" ? "Custom..." : option).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppPalette.paper)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                if selectedModelOption == "custom" {
                    TextField("Enter custom model name...", text: $model)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.callout)
                        .padding(14)
                        .background(AppPalette.paper)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(18)
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 22))

            VStack(alignment: .leading, spacing: 12) {
                LabelText("Speech recognition")
                Picker("Speech language", selection: $speechLocale) {
                    Text("English").tag("en-US")
                    Text("中文").tag("zh-CN")
                }
                .pickerStyle(.segmented)
                Text("练英文时选 English；需要中文救援时可以切到中文。")
                    .font(.caption)
                    .foregroundStyle(AppPalette.muted)
            }
            .padding(18)
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 22))

            VStack(alignment: .leading, spacing: 8) {
                Text("Personal testing note")
                    .font(.headline)
                Text("This stores your key on this iPhone for quick testing. For a real public app, move the API call to your own server and never ship a secret key in the app.")
                    .font(.caption)
                    .foregroundStyle(AppPalette.muted)
                    .lineSpacing(2)
            }
            .padding(18)
            .background(AppPalette.sun.opacity(0.18))
            .clipShape(RoundedRectangle(cornerRadius: 20))

            Spacer()

            Button("Done", action: back)
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .onAppear {
            if currentPredefinedModels.contains(model) {
                selectedModelOption = model
            } else {
                selectedModelOption = "custom"
            }
        }
        .onChange(of: provider) { newValue in
            let defaultModel = newValue == "openrouter" ? "openai/gpt-4o-mini" : "gpt-4o-mini"
            model = defaultModel
            selectedModelOption = defaultModel
        }
        .onChange(of: selectedModelOption) { newValue in
            if newValue != "custom" {
                model = newValue
            }
        }
    }
}

struct ChatBubble: View {
    let text: String
    let isMe: Bool
    var actionTitle: String?
    var speakAction: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Text(text)
                    .font(.subheadline)
                    .lineSpacing(2)
                if !isMe, let speakAction {
                    Button(action: speakAction) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.caption)
                    }
                    .foregroundStyle(AppPalette.sageDark)
                }
            }
            if let actionTitle {
                Button(actionTitle, action: {})
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppPalette.sageDark)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(AppPalette.mint.opacity(0.7))
                    .clipShape(Capsule())
            }
        }
        .padding(14)
        .foregroundStyle(isMe ? .white : AppPalette.ink)
        .background(isMe ? AppPalette.sageDark : .white)
        .clipShape(
            .rect(
                topLeadingRadius: 20,
                bottomLeadingRadius: isMe ? 20 : 7,
                bottomTrailingRadius: isMe ? 7 : 20,
                topTrailingRadius: 20
            )
        )
        .shadow(color: .black.opacity(0.07), radius: 14, y: 8)
        .frame(maxWidth: 310, alignment: isMe ? .trailing : .leading)
        .frame(maxWidth: .infinity, alignment: isMe ? .trailing : .leading)
    }
}

struct TopBar: View {
    let title: String
    var systemImage = "chevron.left"
    let back: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Button(action: back) {
                Image(systemName: systemImage)
            }
            .buttonStyle(CircleIconButtonStyle())
            Text(title)
                .font(.title2.weight(.bold))
            Spacer()
        }
    }
}

struct LabelText: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.caption.weight(.bold))
            .textCase(.uppercase)
            .foregroundStyle(AppPalette.muted)
    }
}

struct CircleIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(AppPalette.ink)
            .frame(width: 44, height: 44)
            .background(.white)
            .clipShape(Circle())
            .shadow(color: .black.opacity(configuration.isPressed ? 0.03 : 0.08), radius: 14, y: 8)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(AppPalette.sageDark)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(AppPalette.sageDark)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(.white)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppPalette.line))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

enum AppPalette {
    static let ink = Color(red: 0.09, green: 0.13, blue: 0.11)
    static let muted = Color(red: 0.41, green: 0.45, blue: 0.43)
    static let line = Color(red: 0.87, green: 0.91, blue: 0.88)
    static let paper = Color(red: 0.98, green: 0.99, blue: 0.96)
    static let sage = Color(red: 0.44, green: 0.58, blue: 0.50)
    static let sageDark = Color(red: 0.21, green: 0.36, blue: 0.29)
    static let mint = Color(red: 0.86, green: 0.93, blue: 0.90)
    static let sun = Color(red: 0.95, green: 0.78, blue: 0.43)
    static let coral = Color(red: 0.91, green: 0.54, blue: 0.46)
}
