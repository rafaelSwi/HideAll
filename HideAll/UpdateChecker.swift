import Combine
import Foundation

enum AppInfo {
    /// Marketing version, for example "1.0". Comes from MARKETING_VERSION in the project.
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Build number. Comes from CURRENT_PROJECT_VERSION in the project.
    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
    }
}

enum UpdateStatus: Equatable {
    case idle
    case checking
    case upToDate
    case available(version: String, page: URL)
    case noReleases
    case failed
}

enum UpdateChecker {
    static let repository = "rafaelSwi/HideAll"
    static let releasesPage = URL(string: "https://github.com/\(repository)/releases")!
    private static let latestReleaseAPI = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")!

    private struct Release: Decodable {
        let tagName: String
        let htmlUrl: String
    }

    /// Asks GitHub for the latest published release and compares it with the running version.
    static func check() async -> UpdateStatus {
        var request = URLRequest(url: latestReleaseAPI)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("HideAll/\(AppInfo.version)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return .failed }
            if http.statusCode == 404 { return .noReleases }
            guard http.statusCode == 200 else { return .failed }

            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let release = try decoder.decode(Release.self, from: data)

            guard isNewer(release.tagName, than: AppInfo.version) else { return .upToDate }
            let page = URL(string: release.htmlUrl) ?? releasesPage
            return .available(version: release.tagName, page: page)
        } catch {
            return .failed
        }
    }

    /// Compares tags such as "v2.3" with versions such as "1.0", one number at a time.
    static func isNewer(_ remote: String, than local: String) -> Bool {
        let remoteParts = numbers(in: remote)
        let localParts = numbers(in: local)
        let count = max(remoteParts.count, localParts.count)
        let remoteFull = remoteParts + Array(repeating: 0, count: count - remoteParts.count)
        let localFull = localParts + Array(repeating: 0, count: count - localParts.count)
        return localFull.lexicographicallyPrecedes(remoteFull)
    }

    private static func numbers(in version: String) -> [Int] {
        var text = version.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.first == "v" || text.first == "V" {
            text.removeFirst()
        }
        return text.split(separator: ".").map { part in
            Int(part.prefix(while: { $0.isNumber })) ?? 0
        }
    }
}

/// Drives the "Check for Updates" section in Settings.
@MainActor
final class UpdateStore: ObservableObject {
    @Published private(set) var status: UpdateStatus = .idle

    func check() {
        status = .checking
        Task {
            status = await UpdateChecker.check()
        }
    }
}
