import SwiftUI

/// Connects to the car, and shows what arrives and how well the adapter keeps up.
struct CarSettings: View {
    let model: DashboardModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        let car = model.car
        Form {
            Section {
                LabeledContent("Status", value: car.statusText)
                if car.status == .notAllowed {
                    Button("Allow Bluetooth in iPhone Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                }
                Button(model.source == .car ? "Disconnect and show the demo" : "Connect and show the car") { model.source = model.source == .car ? .demo : .car }
            } footer: { note(car.advice) }
            .listRowBackground(SettingsPanel.row)
            if car.check.started != nil {
                Section {
                    LabeledContent("Result", value: car.check.verdict.text)
                    LabeledContent("Longest pause", value: String(format: "%.0f ms", car.check.longestPause * 1000))
                    LabeledContent("Overflows", value: String(car.check.overflows))
                    LabeledContent("Damaged messages", value: String(car.check.damaged))
                    LabeledContent("Interruptions", value: String(car.check.interruptions))
                    ShareLink("Share these results", item: car.report)
                } header: { heading("Connection check") } footer: {
                    note("The result settles after 20 seconds. The longest pause is the longest wait between two RPM readings.")
                }
                .listRowBackground(SettingsPanel.row)
                Section {
                    ForEach(CarSignal.allCases, id: \.self) { signal in
                        VStack(alignment: .leading, spacing: 2) {
                            LabeledContent(signal.name, value: car.shown.text(signal))
                            Text(car.check.rateText(signal)).font(.footnote).foregroundStyle(Luce.muted)
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: { heading("From the car") } footer: {
                    note("These were worked out on other MX-5s and still need checking on this one.")
                }
                .listRowBackground(SettingsPanel.row)
                .monospacedDigit()
            }
        }
        .scrollContentBackground(.hidden)
        .background(SettingsPanel.page)
        .navigationTitle("Car connection")
    }
}

extension CarLink {
    var statusText: String {
        switch status {
        case .off: "Not connected"
        case .searching: "Looking for the OBDLink CX"
        case .connecting: "Connecting"
        case .settingUp: "Setting up"
        case .listening: isQuiet ? "Connected, but the car is silent" : "Listening to the car"
        case .bluetoothOff: "Bluetooth is off"
        case .notAllowed: "Bluetooth is not allowed"
        case .notPaired: "Not paired"
        case .failed: "Not working"
        }
    }

    /// For the dashboard, while no readings arrive.
    var waitingText: String {
        switch status {
        case .listening: "The car is silent. Is the ignition on?"
        case .notAllowed, .notPaired, .failed: statusText + ". See Settings, Car connection."
        default: statusText
        }
    }

    var advice: String {
        switch status {
        case .off, .connecting, .settingUp: "Plug in the OBDLink CX and switch the ignition on. The app only listens; it sends nothing to the car."
        case .searching: "Plug in the OBDLink CX and switch the ignition on. The first time, connect within five minutes of plugging it in, and accept when the iPhone asks to pair. Close any other app that uses the adapter."
        case .listening: isQuiet ? "Switch the ignition on." : "The gauges show the car. The app only listens; it sends nothing to the car."
        case .bluetoothOff: "Turn Bluetooth on in Control Center or iPhone Settings."
        case .notAllowed: "Without Bluetooth the app cannot reach the adapter."
        case .notPaired: "Unplug the adapter and plug it back in, disconnect, then connect again within five minutes and accept when the iPhone asks to pair."
        case .failed(let reason): reason + " Unplug the adapter, plug it back in and connect again."
        }
    }

    /// Plain text to send on. It holds no VIN, place or anything else about the driver.
    var report: String {
        (["Roadster Console connection check", "Result: \(check.verdict.text)",
          String(format: "%.0f seconds, longest pause %.0f ms", check.seconds, check.longestPause * 1000),
          "Overflows \(check.overflows), damaged \(check.damaged), interruptions \(check.interruptions)"]
            + CarSignal.allCases.map { String(format: "0x%03X ", $0.rawValue) + "\($0.name): \(shown.text($0)) (\(check.rateText($0)))" })
            .joined(separator: "\n")
    }
}

extension LinkCheck {
    func rateText(_ signal: CarSignal) -> String {
        guard counts[signal] != nil else { return "Nothing received" }
        let now = "\(Int(WebMath.round(rate(signal)))) a second"
        return signal.usualRate.map { "\(now), usually \(Int($0))" } ?? now
    }
}

extension LinkCheck.Verdict {
    var text: String {
        switch self {
        case .waiting: "Waiting for the car"
        case .measuring: "Measuring"
        case .good: "Keeping up"
        case .struggling: "Not keeping up"
        }
    }
}

extension CarReadings {
    /// The raw reading, for comparing with the car.
    func text(_ signal: CarSignal) -> String {
        func number(_ value: Double?, _ unit: String, _ places: Int = 0) -> String { value.map { String(format: "%.\(places)f\(unit)", $0) } ?? "—" }
        return switch signal {
        case .engine: "\(number(rpm, " rpm")) · \(number(speed, " km/h", 1)) · \(number(accelerator, "%%"))"
        case .brake: "\(number(brake, " bar", 1)) · \(number(yaw, " °/s", 1))"
        case .steering: number(steering, "°", 1)
        case .clutchSwitch: clutchSwitch.map { $0 ? "Pressed" : "Released" } ?? "—"
        case .clutch: "\(clutchState.map { "Raw \($0)" } ?? "—") · \(number(barometer, " kPa", 1))"
        case .gear: "\(gear.map(String.init) ?? "—") · \(number(manifold, " kPa"))"
        case .gearRatio: isNeutral == true ? "Neutral" : ratioGear.map(String.init) ?? "—"
        case .wheels: wheels.map { $0.map { String(format: "%.1f", $0) }.joined(separator: " ") + " km/h" } ?? "—"
        case .coolant: number(coolant, " °C")
        case .fuel: number(fuel, "%%")
        case .intake: number(intake, " °C")
        }
    }
}
