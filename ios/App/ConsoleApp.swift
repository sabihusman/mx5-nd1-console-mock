import SwiftUI

@main
struct ConsoleApp: App {
    @State private var showsNotice = true

    var body: some Scene {
        WindowGroup {
            dashboard
                .ignoresSafeArea()
                .overlay(alignment: .top) {
                    if showsNotice {
                        Text("Simulated drive · not connected to the car")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color(red: 254 / 255, green: 230 / 255, blue: 120 / 255), in: .capsule)
                            .padding(.top, 10)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                }
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .all)
                .task {
                    try? await Task.sleep(for: .seconds(5))
                    withAnimation { showsNotice = false }
                }
        }
    }
}

private extension ConsoleApp {
    /// The web page stays until the native windows match it. Debug builds show the native ones
    /// when launched with `-MX5Native YES`.
    @ViewBuilder var dashboard: some View {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "MX5Native") { ConsoleScreen(model: native) } else { ConsoleView() }
        #else
        ConsoleView()
        #endif
    }
}

#if DEBUG
/// `-MX5Window engine` opens on another window; `-MX5Warning coolant` (or `voltage`) shows a warning;
/// `-MX5Theme light` picks the theme.
@MainActor private let native: DashboardModel = {
    let model = DashboardModel(defaults: .standard)
    model.window = UserDefaults.standard.string(forKey: "MX5Window").flatMap(ConsoleWindow.init) ?? .drive
    if let theme = UserDefaults.standard.string(forKey: "MX5Theme").flatMap(Theme.init) { model.theme = theme }
    model.show(UserDefaults.standard.string(forKey: "MX5Warning").flatMap(DriveSimulation.WarningSample.init))
    return model
}()
#endif

private struct ConsoleView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ConsoleViewController { ConsoleViewController() }
    func updateUIViewController(_ controller: ConsoleViewController, context: Context) {}
}
