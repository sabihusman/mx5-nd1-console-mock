import SwiftUI

@main
struct ConsoleApp: App {
    @State private var showsNotice = true

    var body: some Scene {
        WindowGroup {
            ConsoleView()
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

private struct ConsoleView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ConsoleViewController { ConsoleViewController() }
    func updateUIViewController(_ controller: ConsoleViewController, context: Context) {}
}
