import Foundation
import Combine

struct JiraIssueSummary: Identifiable {
    let id: String
    let key: String
    let summary: String
    let status: String
    let url: URL
}

struct JiraConnectorConfig: Codable, Equatable {
    var siteURL: String = ""   // e.g. https://yourteam.atlassian.net
    var email: String = ""
    var jql: String = "assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC"
    var enabled: Bool = false
}

/// Fetches issues via the Jira Cloud REST API using email + API token
/// (Basic auth over HTTPS, the mechanism Atlassian's own docs recommend for
/// personal scripts/integrations). The token lives in Keychain.
final class JiraManager: ObservableObject {
    @Published var config: JiraConnectorConfig { didSet { persistConfig() } }
    @Published var issues: [JiraIssueSummary] = []
    @Published var lastError: String?

    private let keychainAccount = "jira-api-token"
    private var timer: Timer?

    init() {
        if let data = UserDefaults.standard.data(forKey: "jiraConnectorConfig"),
           let decoded = try? JSONDecoder().decode(JiraConnectorConfig.self, from: data) {
            config = decoded
        } else {
            config = JiraConnectorConfig()
        }
    }

    var token: String? {
        get { KeychainHelper.get(account: keychainAccount) }
        set {
            if let newValue { KeychainHelper.set(newValue, account: keychainAccount) }
            else { KeychainHelper.delete(account: keychainAccount) }
        }
    }

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        guard config.enabled, let token, !token.isEmpty, !config.email.isEmpty, !config.siteURL.isEmpty else {
            issues = []
            return
        }
        let trimmedSite = config.siteURL.trimmingCharacters(in: .whitespaces)
        guard var components = URLComponents(string: trimmedSite + "/rest/api/3/search") else { return }
        components.queryItems = [
            URLQueryItem(name: "jql", value: config.jql),
            URLQueryItem(name: "maxResults", value: "20")
        ]
        guard let url = components.url else { return }

        guard let credentialsData = "\(config.email):\(token)".data(using: .utf8) else { return }
        let base64 = credentialsData.base64EncodedString()

        var request = URLRequest(url: url)
        request.setValue("Basic \(base64)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            guard let self else { return }
            if let error {
                DispatchQueue.main.async { self.lastError = error.localizedDescription }
                return
            }
            guard let data else { return }

            struct Response: Decodable {
                struct Issue: Decodable {
                    struct Fields: Decodable {
                        struct Status: Decodable { let name: String }
                        let summary: String
                        let status: Status
                    }
                    let key: String
                    let fields: Fields
                }
                let issues: [Issue]
            }

            guard let decoded = try? JSONDecoder().decode(Response.self, from: data) else {
                DispatchQueue.main.async { self.lastError = "Couldn't parse response" }
                return
            }

            let items = decoded.issues.compactMap { issue -> JiraIssueSummary? in
                guard let url = URL(string: "\(trimmedSite)/browse/\(issue.key)") else { return nil }
                return JiraIssueSummary(id: issue.key, key: issue.key, summary: issue.fields.summary, status: issue.fields.status.name, url: url)
            }
            DispatchQueue.main.async {
                self.issues = items
                self.lastError = nil
            }
        }.resume()
    }

    private func persistConfig() {
        guard let data = try? JSONEncoder().encode(config) else { return }
        UserDefaults.standard.set(data, forKey: "jiraConnectorConfig")
    }
}
