import CoreLocation
import UIKit
import WebKit

/// The design places its corner controls itself, so the page must not also apply the phone's safe area.
private final class CanvasWebView: WKWebView {
    override var safeAreaInsets: UIEdgeInsets { .zero }
}

final class ConsoleViewController: UIViewController {
    private var webView: WKWebView!
    private let tilt = PhoneTilt()
    private let location = OneShotLocation()
    private var observations: [NSKeyValueObservation] = []
    private var geometryObservation: NSKeyValueObservation?
    private var pageReady = false
    private var coordinate: CLLocationCoordinate2D?

    override func viewDidLoad() {
        super.viewDidLoad()
        let configuration = WKWebViewConfiguration()
        let content = configuration.userContentController
        content.addUserScript(WKUserScript(source: ConsolePage.bridgeScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.addUserScript(WKUserScript(source: ConsolePage.styleScript, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        content.addScriptMessageHandler(self, contentWorld: .page, name: "location")

        webView = CanvasWebView(frame: ConsolePage.frame(in: view.bounds), configuration: configuration)
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsLinkPreview = false
        #if DEBUG
        webView.isInspectable = true
        #endif
        view.backgroundColor = UIColor(named: "ConsoleBackground")
        view.addSubview(webView)

        // The page publishes its background as its theme colour; use it for any margin around the canvas.
        observations.append(webView.observe(\.themeColor) { [weak self] webView, _ in
            if let color = webView.themeColor { self?.view.backgroundColor = color }
        })
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(resume), name: UIApplication.didBecomeActiveNotification, object: nil)
        center.addObserver(self, selector: #selector(pause), name: UIApplication.willResignActiveNotification, object: nil)
        loadPage()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        webView.frame = ConsolePage.frame(in: view.bounds)
        updateCameraSide()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Turning the phone end over end changes neither size nor layout, so watch the scene itself.
        geometryObservation = view.window?.windowScene?.observe(\.effectiveGeometry) { [weak self] _, _ in
            DispatchQueue.main.async { self?.updateCameraSide() }
        }
        resume()
    }

    private func loadPage() {
        pageReady = false
        do {
            webView.loadHTMLString(try ConsolePage.html(), baseURL: ConsolePage.origin)
        } catch {
            assertionFailure("Dashboard page could not be prepared: \(error)")
            let label = UILabel()
            label.text = "The dashboard could not be loaded."
            label.textColor = .white
            label.textAlignment = .center
            label.frame = view.bounds
            label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.addSubview(label)
        }
    }

    private func updateCameraSide() {
        guard pageReady, let orientation = view.window?.windowScene?.effectiveGeometry.interfaceOrientation else { return }
        // landscapeRight puts the bottom of the phone, and so the charging port, on the right.
        webView.evaluateJavaScript("mx5CameraSide('\(orientation == .landscapeLeft ? "right" : "left")')")
    }

    @objc private func resume() {
        UIApplication.shared.isIdleTimerDisabled = true
        startTilt()
        // Asks for permission on first launch, then refreshes each time the app is opened.
        location.request { [weak self] result in
            guard let self, case .success(let coordinate) = result else { return }
            self.coordinate = coordinate
            self.sendLocation()
            if UIApplication.shared.applicationState == .active { self.startTilt() } // now with true north
        }
    }

    private func startTilt() {
        tilt.start(trueNorth: coordinate != nil, side: { [weak self] in
            self?.view.window?.windowScene?.effectiveGeometry.interfaceOrientation ?? .landscapeRight
        }) { [weak self] reading in
            guard let self, self.pageReady else { return }
            self.webView.evaluateJavaScript("mx5Sun.axes=\(reading.axes?.json ?? "null");mx5Tilt(\(reading.beta),\(reading.gamma))")
        }
    }

    private func sendLocation() {
        guard pageReady, let coordinate else { return }
        webView.evaluateJavaScript("mx5Sun.location={lat:\(coordinate.latitude),lon:\(coordinate.longitude)}")
    }

    @objc private func pause() {
        UIApplication.shared.isIdleTimerDisabled = false
        tilt.stop()
    }
}

extension ConsoleViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        pageReady = true
        updateCameraSide()
        sendLocation()
    }

    /// The app shows one bundled page and never browses anywhere else.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(action.request.url == ConsolePage.origin && action.navigationType == .other ? .allow : .cancel)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { loadPage() }
}

extension ConsoleViewController: WKScriptMessageHandlerWithReply {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping (Any?, String?) -> Void) {
        location.request { result in
            switch result {
            case .success(let c): replyHandler(["latitude": c.latitude, "longitude": c.longitude], nil)
            case .failure(let error): replyHandler(nil, error.localizedDescription)
            }
        }
    }
}
