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
        if UserDefaults.standard.bool(forKey: "MX5Native") { DrivingWindow(model: DashboardModel()) } else { ConsoleView() }
        #else
        ConsoleView()
        #endif
    }
}

private struct ConsoleView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ConsoleViewController { ConsoleViewController() }
    func updateUIViewController(_ controller: ConsoleViewController, context: Context) {}
}
