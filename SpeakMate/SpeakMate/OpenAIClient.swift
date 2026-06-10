import Foundation

struct OpenAIClient {
    let apiKey: String
    let model: String
    let provider: String

    func send(userText: String, role: AppRole, history: [ChatMessage]) async throws -> String {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw OpenAIError.missingAPIKey
        }

        let urlString = provider == "openrouter" ? "https://openrouter.ai/api/v1/chat/completions" : "https://api.openai.com/v1/chat/completions"
        guard let url = URL(string: urlString) else {
            throw OpenAIError.invalidResponse
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        if provider == "openrouter" {
            request.setValue("SpeakMate iOS", forHTTPHeaderField: "X-Title")
        }

        let systemPrompt = """
        You are an English speaking partner for a Chinese learner.
        Role: \(role.rawValue).
        Keep the conversation natural and continue one question at a time.
        Do not give three examples by default.
        If the learner makes a mistake, give one short gentle tip in simple English, then continue the conversation.
        If the learner uses Chinese, give one natural English sentence they can say, then ask them to try it.
        Keep replies under 70 words.
        """

        var messages = [ChatCompletionMessage(role: "system", content: systemPrompt)]
        messages.append(contentsOf: history.dropLast().suffix(8).map {
            ChatCompletionMessage(role: $0.isMe ? "user" : "assistant", content: $0.text)
        })
        messages.append(ChatCompletionMessage(role: "user", content: userText))

        let defaultModel = provider == "openrouter" ? "openai/gpt-4o-mini" : "gpt-4o-mini"
        let selectedModel = model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? defaultModel : model

        let payload = ChatCompletionRequest(
            model: selectedModel,
            messages: messages,
            maxTokens: 220
        )

        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw OpenAIError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let detail = String(data: data, encoding: .utf8) ?? "Unknown API error"
            throw OpenAIError.apiError("HTTP \(httpResponse.statusCode): \(detail)")
        }

        let decoded = try JSONDecoder().decode(ChatCompletionEnvelope.self, from: data)
        if let text = decoded.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines),
           !text.isEmpty {
            return text
        }

        throw OpenAIError.noText
    }
}

enum OpenAIError: LocalizedError {
    case missingAPIKey
    case invalidResponse
    case apiError(String)
    case noText

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            "Please add your API key in Settings first."
        case .invalidResponse:
            "The API response was invalid."
        case .apiError(let detail):
            detail
        case .noText:
            "The API returned no text."
        }
    }
}

private struct ChatCompletionRequest: Encodable {
    let model: String
    let messages: [ChatCompletionMessage]
    let maxTokens: Int

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case maxTokens = "max_tokens"
    }
}

private struct ChatCompletionMessage: Encodable {
    let role: String
    let content: String
}

private struct ChatCompletionEnvelope: Decodable {
    let choices: [ChatChoice]
}

private struct ChatChoice: Decodable {
    let message: ChatMessageContent
}

private struct ChatMessageContent: Decodable {
    let content: String
}
