import WebKit

/// The approved web design, which the native windows are compared with. It is not part of the app.
@MainActor
enum WebPage {
    /// Gives the page a secure origin. `.invalid` can never resolve to a real site.
    static let origin = URL(string: "https://mx5-console.invalid/")!
    private static let webViewport = "width=device-width,initial-scale=1,viewport-fit=cover"

    enum LoadError: Error { case missingPage, viewportChanged }

    /// The page, laid out at the design's own width.
    static func html() throws -> String {
        guard let url = Bundle(for: WebPageView.self).url(forResource: "dashboard", withExtension: "html") else { throw LoadError.missingPage }
        let source = try String(contentsOf: url, encoding: .utf8)
        guard let range = source.range(of: webViewport) else { throw LoadError.viewportChanged }
        return source.replacingCharacters(in: range, with: "width=874,user-scalable=no,viewport-fit=cover")
    }

    /// Puts the corner controls where the app has them, clear of the phone's rounded corners.
    static let styleScript = """
    (() => {
      const style = document.createElement('style');
      style.textContent = `
        .sun-compass { left: 15px !important; top: 15px !important; }
        .header-end #drawer-toggle { right: 15px !important; top: 15px !important; }
        .window-nav { bottom: 15px !important; }
        .window-nav.prev { left: 15px !important; }
        .window-nav.next { right: 15px !important; }`;
      document.head.append(style);
    })();
    """
}

/// The design places its corner controls itself, so the page must not also apply the phone's safe area.
final class WebPageView: WKWebView {
    override var safeAreaInsets: UIEdgeInsets { .zero }
}
