import Foundation
import Combine

enum LLMProvider: String, CaseIterable, Codable {
    case openAI, ollama

    var displayName: String {
        switch self {
        case .openAI: return "OpenAI"
        case .ollama: return "Ollama (local)"
        }
    }
}

struct LLMConnectorConfig: Codable, Equatable {
    var provider: LLMProvider = .ollama
    var openAIModel: String = "gpt-4o-mini"
    var ollamaBaseURL: String = "http://localhost:11434"
    var ollamaModel: String = "llama3.2"
    var targetLanguage: String = "Spanish"
}

/// Sends the given text to either OpenAI's API (needs your own key, kept in
/// Keychain) or a local Ollama server (no key, nothing leaves your
/// machine) for translation. This is the only optional connector that can
/// send arbitrary clipboard/typed text off-device via OpenAI — it's off by
/// default (Ollama-first) and only runs when you tap Translate.
final class LLMTranslationManager: ObservableObject {
    @Published var config: LLMConnectorConfig { didSet { persistConfig() } }
    @Published var isTranslating = false
    @Published var lastResult: String?
    @Published var lastError: String?

    private let keychainAccount = "openai-api-key"

    init() {
        if let data = UserDefaults.standard.data(forKey: "llmConnectorConfig"),
           let decoded = try? JSONDecoder().decode(LLMConnectorConfig.self, from: data) {
            config = decoded
        } else {
            config = LLMConnectorConfig()
        }
    }

    var apiKey: String? {
        get { KeychainHelper.get(account: keychainAccount) }
        set {
            if let newValue { KeychainHelper.set(newValue, account: keychainAccount) }
            else { KeychainHelper.delete(account: keychainAccount) }
        }
    }

    func translate(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        isTranslating = true
        lastError = nil
        switch config.provider {
        case .openAI: translateWithOpenAI(text)
        case .ollama: translateWithOllama(text)
        }
    }

    private func prompt(for text: String) -> String {
        "Translate the following text to \(config.targetLanguage). Reply with only the translation, no notes:\n\n\(text)"
    }

    private func translateWithOpenAI(_ text: String) {
        guard let apiKey, !apiKey.isEmpty, let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
            finish(error: "Set an OpenAI API key in Settings first.")
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "model": config.openAIModel,
            "messages": [["role": "user", "content": prompt(for: text)]]
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            guard let self else { return }
            if let error { self.finish(error: error.localizedDescription); return }
            guard let data else { self.finish(error: "No response"); return }
            struct Response: Decodable {
                struct Choice: Decodable {
                    struct Message: Decodable { let content: String }
                    let message: Message
                }
                let choices: [Choice]
            }
            guard let decoded = try? JSONDecoder().decode(Response.self, from: data),
                  let text = decoded.choices.first?.message.content else {
                self.finish(error: "Couldn't parse response")
                return
            }
            self.finish(result: text.trimmingCharacters(in: .whitespacesAndNewlines))
        }.resume()
    }

    private func translateWithOllama(_ text: String) {
        guard let url = URL(string: "\(config.ollamaBaseURL)/api/generate") else {
            finish(error: "Invalid Ollama URL")
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["model": config.ollamaModel, "prompt": prompt(for: text), "stream": false]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            guard let self else { return }
            if let error { self.finish(error: "Is Ollama running? (\(error.localizedDescription))"); return }
            guard let data else { self.finish(error: "No response"); return }
            struct Response: Decodable { let response: String }
            guard let decoded = try? JSONDecoder().decode(Response.self, from: data) else {
                self.finish(error: "Couldn't parse response")
                return
            }
            self.finish(result: decoded.response.trimmingCharacters(in: .whitespacesAndNewlines))
        }.resume()
    }

    private func finish(result: String? = nil, error: String? = nil) {
        DispatchQueue.main.async {
            self.isTranslating = false
            self.lastResult = result
            self.lastError = error
        }
    }

    private func persistConfig() {
        guard let data = try? JSONEncoder().encode(config) else { return }
        UserDefaults.standard.set(data, forKey: "llmConnectorConfig")
    }
}
