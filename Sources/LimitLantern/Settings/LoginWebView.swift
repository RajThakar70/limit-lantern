import SwiftUI
import WebKit

/// The provider's own login page. Cookies persist in the app's web data store.
struct LoginWebView: NSViewRepresentable {
    let url: URL
    @Binding var address: String

    /// What to show as the page's address: the real host, with a warning unless it is https.
    static func address(_ url: URL?) -> String {
        guard let url, let host = url.host() else { return "" }
        return url.scheme == "https" ? host : "Not secure: \(host)"
    }

    func makeCoordinator() -> Coordinator { Coordinator(address: $address) }

    func makeNSView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.uiDelegate = context.coordinator
        context.coordinator.show(view)
        view.load(URLRequest(url: url))
        return view
    }

    func updateNSView(_ view: WKWebView, context: Context) {}

    /// "Sign in with Google/Apple" opens a popup: show it on top of the page.
    @MainActor
    final class Coordinator: NSObject, WKUIDelegate {
        private let address: Binding<String>
        private var pages: [WKWebView] = []             // the last one is on top
        private var watch: NSKeyValueObservation?

        init(address: Binding<String>) { self.address = address }

        /// Follow the address of whichever page is on top.
        func show(_ page: WKWebView) {
            pages.append(page)
            follow()
        }

        private func follow() {
            watch = pages.last?.observe(\.url, options: [.initial, .new]) { [address] page, _ in
                MainActor.assumeIsolated {
                    let text = LoginWebView.address(page.url)
                    Task { @MainActor in address.wrappedValue = text }
                }
            }
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            let popup = WKWebView(frame: webView.bounds, configuration: configuration)
            popup.autoresizingMask = [.width, .height]
            popup.uiDelegate = self
            webView.addSubview(popup)
            show(popup)
            return popup
        }

        func webViewDidClose(_ webView: WKWebView) {
            webView.removeFromSuperview()
            pages.removeAll { $0 === webView }
            follow()
        }
    }
}
