import SwiftUI

@main
struct ConsoleApp: App {
    @State private var model = DashboardModel.launched()

    var body: some Scene {
        WindowGroup {
            ConsoleScreen(model: model)
                .ignoresSafeArea()
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .all)
        }
    }
}

private extension DashboardModel {
    /// Debug builds take launch arguments for checking looks: `-MX5Window engine` opens on another window,
    /// `-MX5Warning coolant` (or `voltage`) shows a warning, and `-MX5Theme light` picks the theme.
    static func launched() -> DashboardModel {
        let model = DashboardModel(defaults: .standard)
        #if DEBUG
        let arguments = UserDefaults.standard
        if let window = arguments.string(forKey: "MX5Window").flatMap(ConsoleWindow.init) { model.window = window }
        if let theme = arguments.string(forKey: "MX5Theme").flatMap(Theme.init) { model.theme = theme }
        model.show(arguments.string(forKey: "MX5Warning").flatMap(DriveSimulation.WarningSample.init))
        #endif
        return model
    }
}
