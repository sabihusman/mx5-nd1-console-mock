import SwiftUI

/// All five windows, drawn once and kept. Sliding moves the finished pictures, so nothing is drawn again on the way.
struct SlidingWindows<Page: View & Equatable>: UIViewControllerRepresentable {
    let stage: DialStage
    /// Draws the windows out of view too, ahead of the first slide.
    let prepares: Bool
    let page: (ConsoleWindow) -> Page
    @Environment(\.colorScheme) private var scheme

    func makeUIViewController(context: Context) -> Deck { Deck() }

    func updateUIViewController(_ deck: Deck, context: Context) {
        deck.scheme = scheme
        deck.page = page
        deck.show(stage.windowsInView, current: stage.window)
        if prepares { deck.prepareTheRest() }
    }

    final class Deck: UIViewController {
        fileprivate var page: ((ConsoleWindow) -> Page)!
        fileprivate var scheme = ColorScheme.dark
        private var hosts: [ConsoleWindow: (host: UIHostingController<Themed>, scheme: ColorScheme)] = [:]
        private var places: [ConsoleWindow: Double] = [:]
        private var preparing: Task<Void, Never>?

        fileprivate struct Themed: View {
            let page: Page
            let scheme: ColorScheme
            var body: some View { page.equatable().environment(\.colorScheme, scheme) }
        }

        deinit { preparing?.cancel() }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .clear
            view.isUserInteractionEnabled = false // `TouchSurface` takes the touches
        }
        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            hosts.keys.forEach(place)
        }

        fileprivate func show(_ windows: [(window: ConsoleWindow, shift: Double)], current: ConsoleWindow) {
            places = Dictionary(uniqueKeysWithValues: windows.map { ($0.window, $0.shift) })
            for window in Set(hosts.keys).union(places.keys) {
                refresh(window)
                hosts[window]?.host.view.accessibilityElementsHidden = window != current
                place(window)
            }
        }

        /// Draws one more window at a time, so that opening the app stays smooth.
        fileprivate func prepareTheRest() {
            guard preparing == nil else { return }
            preparing = Task { [weak self] in
                for window in ConsoleWindow.allCases {
                    try? await Task.sleep(for: .milliseconds(400))
                    guard let self, !Task.isCancelled else { return }
                    guard hosts[window] == nil else { continue }
                    refresh(window)
                    hosts[window]?.host.view.accessibilityElementsHidden = true
                    place(window)
                }
            }
        }

        private func refresh(_ window: ConsoleWindow) {
            let content = Themed(page: page(window), scheme: scheme)
            if let old = hosts[window] {
                if old.host.rootView.page != content.page || old.scheme != scheme { old.host.rootView = content; hosts[window]!.scheme = scheme }
                return
            }
            let host = UIHostingController(rootView: content)
            host.safeAreaRegions = []
            host.view.backgroundColor = .clear
            addChild(host)
            view.addSubview(host.view)
            host.didMove(toParent: self)
            hosts[window] = (host, scheme)
        }

        /// Windows out of view wait just past the edge rather than hidden, since iOS does not draw hidden ones.
        private func place(_ window: ConsoleWindow) {
            guard let view = hosts[window]?.host.view else { return }
            let size = self.view.bounds.size, centre = CGPoint(x: size.width * (0.5 + (places[window] ?? 2)), y: size.height / 2)
            if view.bounds.size != size { view.bounds = CGRect(origin: .zero, size: size) }
            if view.center != centre { view.center = centre }
        }
    }
}
