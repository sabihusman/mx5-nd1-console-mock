import Foundation

/// Adapts the bundled web dashboard to the app without changing its design.
enum ConsolePage {
    static let canvas = CGSize(width: 874, height: 402)
    /// Gives the page a secure origin with persistent storage. `.invalid` can never resolve to a real site.
    static let origin = URL(string: "https://mx5-console.invalid/")!

    static let webViewport = "width=device-width,initial-scale=1,viewport-fit=cover"
    /// Lays the page out at the canvas width, whatever the phone's size, and stops zoom on taps and menus.
    static let appViewport = "width=874,user-scalable=no,viewport-fit=cover"

    enum LoadError: Error { case missingPage, viewportChanged }

    static func html(bundle: Bundle = .main) throws -> String {
        guard let url = bundle.url(forResource: "dashboard", withExtension: "html") else { throw LoadError.missingPage }
        return try adapt(String(contentsOf: url, encoding: .utf8))
    }

    static func adapt(_ source: String) throws -> String {
        guard let range = source.range(of: webViewport) else { throw LoadError.viewportChanged }
        return source.replacingCharacters(in: range, with: appViewport)
    }

    /// Largest canvas-shaped rectangle centred in the screen.
    static func frame(in bounds: CGRect) -> CGRect {
        let scale = min(bounds.width / canvas.width, bounds.height / canvas.height)
        let size = CGSize(width: canvas.width * scale, height: canvas.height * scale)
        return CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2, width: size.width, height: size.height)
    }

    /// Runs before the page's own scripts. Tilt and location come from the app, so the page
    /// needs neither the browser's tap-to-allow step nor its website-style prompts.
    static let bridgeScript = """
    (() => {
      class NativeOrientationEvent extends Event {
        constructor(type, init) { super(type); this.beta = init.beta; this.gamma = init.gamma; this.alpha = 0; }
      }
      window.DeviceOrientationEvent = NativeOrientationEvent;
      window.mx5Tilt = (beta, gamma) => window.dispatchEvent(new NativeOrientationEvent('deviceorientation', { beta, gamma }));
      // Real sun inputs read by the dashboard: the live clock from the start, then location and orientation.
      window.mx5Sun = { location: null, axes: null };
      window.mx5CameraSide = side => { document.documentElement.dataset.cameraSide = side; };
      Object.defineProperty(navigator, 'geolocation', { value: {
        getCurrentPosition(success, failure) {
          window.webkit.messageHandlers.location.postMessage(null).then(
            p => success({ coords: { latitude: p.latitude, longitude: p.longitude } }),
            e => failure && failure(e));
        }
      }});
    })();
    """

    /// Hides the browser-only download link, and keeps controls clear of the front camera and rounded corners.
    static let styleScript = """
    (() => {
      const style = document.createElement('style');
      style.textContent = `
        #download { display: none !important; }
        .review-drawer { padding-left: 64px !important; padding-right: 64px !important; }
        /* Far enough in for the round corner controls to clear the display's rounded corners. */
        .sun-compass { left: 15px !important; top: 15px !important; }
        .header-end #drawer-toggle { right: 15px !important; top: 15px !important; }
        .window-nav { bottom: 15px !important; }
        .window-nav.prev { left: 15px !important; }
        .window-nav.next { right: 15px !important; }
        html, body { -webkit-touch-callout: none; -webkit-user-select: none; user-select: none; }
        html[data-camera-side="right"] .window-dots { right: auto; left: 16px; }`;
      document.head.append(style);
      // iOS draws this arrow as an emoji unless asked for the text form.
      const arrow = document.getElementById('blip')?.firstChild;
      if (arrow?.nodeType === Node.TEXT_NODE) arrow.data = arrow.data.replace('↘', '↘\\uFE0E');
    })();
    """
}
