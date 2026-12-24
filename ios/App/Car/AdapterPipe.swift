import Foundation

/// Seconds on a clock that never jumps.
func uptime() -> Double { ProcessInfo.processInfo.systemUptime }

/// Carries text to and from the adapter. The app uses Bluetooth; tests and the simulator use a pretend adapter.
protocol AdapterPipe: AnyObject {
    /// Called on the main thread.
    var onEvent: ((PipeEvent) -> Void)? { get set }
    /// Looks for the adapter and keeps trying until closed.
    func open()
    func send(_ text: String)
    func close()
}

enum PipeEvent: Equatable {
    case searching, connecting, ready, lost
    /// Text and when it arrived, by `uptime()`, so a busy screen does not look like a slow adapter.
    case received(Data, at: Double)
    case bluetoothOff, notAllowed, notPaired
}
