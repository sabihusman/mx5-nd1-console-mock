import Foundation

/// The five windows, in the order the corner buttons go round. Raw values match the web app's page names.
enum ConsoleWindow: String, CaseIterable {
    case drive, engine, session, dynamics, school

    var name: String {
        switch self {
        case .drive: "Driving"
        case .engine: "Engine"
        case .session: "Session"
        case .dynamics: "Dynamics"
        case .school: "Drive School"
        }
    }
    var next: ConsoleWindow { moved(by: 1) }
    var previous: ConsoleWindow { moved(by: -1) }

    private func moved(by step: Int) -> ConsoleWindow {
        Self.allCases[(Self.allCases.firstIndex(of: self)! + step + 5) % 5]
    }
}
