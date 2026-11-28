import Foundation
import WebKit

/// GET requests carrying the cookies from the in-app sign-in.
enum Session {
    /// No cache and no cookie jar: replies hold account details and must not reach the disk.
    static let network: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        return URLSession(configuration: configuration)
    }()

    /// Only cookies belonging to `host` are ever sent to it.
    static func matches(cookieDomain: String, host: String) -> Bool {
        let domain = cookieDomain.hasPrefix(".") ? String(cookieDomain.dropFirst()) : cookieDomain
        return host == domain || host.hasSuffix("." + domain)
    }

    @MainActor
    static func cookies(for host: String) async -> [HTTPCookie] {
        let store = WKWebsiteDataStore.default()
        // Saved cookies read as empty after launch until the store is loaded; this loads it.
        _ = await store.dataRecords(ofTypes: [WKWebsiteDataTypeCookies])
        return await store.httpCookieStore.allCookies()
            .filter { matches(cookieDomain: $0.domain, host: host) }
    }

    /// Google, Apple and friends: left behind, they would sign you straight back in.
    private static let identityDomains = ["google.com", "youtube.com", "apple.com", "github.com",
                                          "microsoft.com", "live.com", "microsoftonline.com"]

    /// Whether signing out of `id` removes data stored for `domain`.
    static func clearedBySignOut(_ domain: String, of id: ProviderID) -> Bool {
        let domain = domain.hasPrefix(".") ? String(domain.dropFirst()) : domain
        return (id.ownDomains + identityDomains).contains { domain == $0 || domain.hasSuffix("." + $0) }
    }

    /// Removes this provider's sign-in, and any identity-provider sign-in, from the app.
    @MainActor
    static func signOut(_ id: ProviderID) async {
        let store = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        let records = await store.dataRecords(ofTypes: types)
            .filter { clearedBySignOut($0.displayName, of: id) }
        await store.removeData(ofTypes: types, for: records)
        for cookie in await store.httpCookieStore.allCookies() where clearedBySignOut(cookie.domain, of: id) {
            await store.httpCookieStore.deleteCookie(cookie)
        }
    }

    static func get(_ url: URL, cookies: [HTTPCookie], bearer: String? = nil) async throws -> (Data, Int) {
        var request = URLRequest(url: url)
        request.httpShouldHandleCookies = false
        request.allHTTPHeaderFields = HTTPCookie.requestHeaderFields(with: cookies)
        if let bearer { request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization") }
        let (data, response) = try await network.data(for: request, delegate: NoRedirects())
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    /// A redirect would forward the cookie header somewhere else, so don't follow it.
    private final class NoRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest) async -> URLRequest? { nil }
    }
}
