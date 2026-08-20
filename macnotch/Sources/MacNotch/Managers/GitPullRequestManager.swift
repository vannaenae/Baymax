import Foundation
import Combine

struct PullRequestSummary: Identifiable {
    let id: String
    let title: String
    let url: URL
    let author: String
    let isDraft: Bool
    let source: String
}

enum GitProvider: String, CaseIterable, Codable {
    case github, gitlab, bitbucket

    var displayName: String {
        switch self {
        case .github: return "GitHub"
        case .gitlab: return "GitLab"
        case .bitbucket: return "Bitbucket"
        }
    }
}

struct GitConnectorConfig: Codable, Equatable {
    var provider: GitProvider = .github
    var baseAPIURL: String = "https://gitlab.com/api/v4"
    var username: String = ""
    var enabled: Bool = false
}

/// Fetches your own open pull/merge requests from GitHub, GitLab, or
/// Bitbucket's public REST APIs. Needs a personal access token with
/// read-only scope, entered in Settings and stored in Keychain — MacNotch
/// never writes anything back to any of these.
final class GitPullRequestManager: ObservableObject {
    @Published var config: GitConnectorConfig { didSet { persistConfig() } }
    @Published var pullRequests: [PullRequestSummary] = []
    @Published var lastError: String?

    private let keychainAccount = "git-pr-token"
    private var timer: Timer?

    init() {
        if let data = UserDefaults.standard.data(forKey: "gitConnectorConfig"),
           let decoded = try? JSONDecoder().decode(GitConnectorConfig.self, from: data) {
            config = decoded
        } else {
            config = GitConnectorConfig()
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
        guard config.enabled, let token, !token.isEmpty, !config.username.isEmpty else {
            pullRequests = []
            return
        }
        switch config.provider {
        case .github: fetchGitHub(token: token)
        case .gitlab: fetchGitLab(token: token)
        case .bitbucket: fetchBitbucket(token: token)
        }
    }

    private func fetchGitHub(token: String) {
        var components = URLComponents(string: "https://api.github.com/search/issues")!
        components.queryItems = [
            URLQueryItem(name: "q", value: "is:pr is:open author:\(config.username)"),
            URLQueryItem(name: "per_page", value: "20")
        ]
        guard let url = components.url else { return }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            self?.handleResponse(data: data, error: error) { data in
                struct Response: Decodable {
                    struct Item: Decodable {
                        struct User: Decodable { let login: String }
                        let number: Int
                        let title: String
                        let html_url: String
                        let user: User
                        let draft: Bool?
                    }
                    let items: [Item]
                }
                let decoded = try JSONDecoder().decode(Response.self, from: data)
                return decoded.items.compactMap { item in
                    guard let url = URL(string: item.html_url) else { return nil }
                    return PullRequestSummary(
                        id: "gh-\(item.number)", title: item.title, url: url,
                        author: item.user.login, isDraft: item.draft ?? false, source: "GitHub"
                    )
                }
            }
        }.resume()
    }

    private func fetchGitLab(token: String) {
        guard var components = URLComponents(string: "\(config.baseAPIURL)/merge_requests") else { return }
        components.queryItems = [
            URLQueryItem(name: "scope", value: "created_by_me"),
            URLQueryItem(name: "state", value: "opened")
        ]
        guard let url = components.url else { return }
        var request = URLRequest(url: url)
        request.setValue(token, forHTTPHeaderField: "PRIVATE-TOKEN")

        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            self?.handleResponse(data: data, error: error) { data in
                struct Item: Decodable {
                    struct Author: Decodable { let username: String }
                    let iid: Int
                    let title: String
                    let web_url: String
                    let author: Author
                    let draft: Bool?
                }
                let decoded = try JSONDecoder().decode([Item].self, from: data)
                return decoded.compactMap { item in
                    guard let url = URL(string: item.web_url) else { return nil }
                    return PullRequestSummary(
                        id: "gl-\(item.iid)", title: item.title, url: url,
                        author: item.author.username, isDraft: item.draft ?? false, source: "GitLab"
                    )
                }
            }
        }.resume()
    }

    private func fetchBitbucket(token: String) {
        guard let url = URL(string: "https://api.bitbucket.org/2.0/pullrequests/\(config.username)?state=OPEN") else { return }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            self?.handleResponse(data: data, error: error) { data in
                struct Response: Decodable {
                    struct Item: Decodable {
                        struct Author: Decodable { let nickname: String }
                        struct Links: Decodable {
                            struct HTML: Decodable { let href: String }
                            let html: HTML
                        }
                        let id: Int
                        let title: String
                        let author: Author
                        let links: Links
                    }
                    let values: [Item]
                }
                let decoded = try JSONDecoder().decode(Response.self, from: data)
                return decoded.values.compactMap { item in
                    guard let url = URL(string: item.links.html.href) else { return nil }
                    return PullRequestSummary(
                        id: "bb-\(item.id)", title: item.title, url: url,
                        author: item.author.nickname, isDraft: false, source: "Bitbucket"
                    )
                }
            }
        }.resume()
    }

    private func handleResponse(data: Data?, error: Error?, parse: (Data) throws -> [PullRequestSummary]) {
        if let error {
            DispatchQueue.main.async { self.lastError = error.localizedDescription }
            return
        }
        guard let data else { return }
        do {
            let items = try parse(data)
            DispatchQueue.main.async {
                self.pullRequests = items
                self.lastError = nil
            }
        } catch {
            DispatchQueue.main.async { self.lastError = "Couldn't parse response" }
        }
    }

    private func persistConfig() {
        guard let data = try? JSONEncoder().encode(config) else { return }
        UserDefaults.standard.set(data, forKey: "gitConnectorConfig")
    }
}
