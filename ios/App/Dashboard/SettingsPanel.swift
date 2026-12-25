import CoreLocation
import SwiftUI

/// Everything the driver can change. A normal iPhone settings page, so it follows the phone's text size and VoiceOver.
struct SettingsPanel: View {
    @Bindable var model: DashboardModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var locationIsOff = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    choice("Theme", $model.theme, [("Dark", .dark), ("Light", .light)])
                    choice("Speed units", $model.unit, [("MPH", .mph), ("KM/H", .kmh)])
                } header: { heading("Display") }
                .listRowBackground(Self.row)
                Section { BackdropPicker(choice: $model.backdrop, theme: model.theme) } header: { heading("Background") } footer: {
                    note("Each has a dark and a light finish, to go with the theme. Soul Red stays red in both.")
                }
                .listRowBackground(Self.row)
                Section {
                    choice("Gauges show", $model.source, [("Demo", .demo), ("Car", .car)])
                    NavigationLink { CarSettings(model: model) } label: { LabeledContent("Car connection", value: model.car.isOn ? "On" : "Off") }
                    if model.source == .car { Button("Start a new trip") { dismiss(); model.startTrip() } }
                } header: { heading("Car") } footer: {
                    note("Car connects to the OBDLink CX and shows what your car sends. Readings the car does not send stay as dashes. Demo shows a simulated drive.")
                }
                .listRowBackground(Self.row)
                dials
                reflections
                if model.source == .demo { Section {
                    Button("Try a downshift") { dismiss(); model.blip() }
                    Button("Restart the drive") { dismiss(); model.restart() }
                } header: { heading("Simulated drive") } footer: {
                    note("Every gauge shows made-up readings. Horsepower and torque are illustrations, not measurements.")
                }
                .listRowBackground(Self.row) }
                #if DEBUG
                review
                #endif
            }
            .scrollContentBackground(.hidden)
            .background(Self.page)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .tint(Self.accent)
        .preferredColorScheme(model.theme == .light ? .light : .dark)
        .onChange(of: scenePhase, initial: true) { locationIsOff = [.denied, .restricted].contains(CLLocationManager().authorizationStatus) }
    }

    static let page = Color(dark: 0x111610, light: 0xe3e7df), row = Color(dark: 0x202827, light: 0xfaf9f3)
    static let accent = Color(dark: 0xfee678, light: 0x805411), on = Color(dark: 0x449469, light: 0x286044)

    private func choice<Value: Hashable>(_ name: String, _ value: Binding<Value>, _ options: [(String, Value)]) -> some View {
        LabeledContent(name) {
            Picker(name, selection: value) { ForEach(options, id: \.1) { Text($0.0).tag($0.1) } }
                .pickerStyle(.segmented)
                .frame(maxWidth: 220)
        }
    }

    private var dials: some View {
        Section {
            ForEach(GaugeSlot.settingsOrder, id: \.self) { slot in
                NavigationLink { SlotSettings(stage: model.stage, slot: slot) } label: {
                    LabeledContent(slot.name, value: model.layout[slot].name)
                }
            }
            Button("Arrange by dragging") { dismiss(); model.arrange() }
            Button("Reset the dials") { model.stage.restoreLayout(); dismiss() }
        } header: { heading("Driving dials") } footer: {
            note("On the Driving window, swipe a dial to turn it to its next choice, or hold it and drag it onto another to swap them. Swipe anywhere else to change window, and tap a dial to enlarge it.")
        }
        .listRowBackground(Self.row)
    }

    private var reflections: some View {
        Section {
            HStack {
                Text("Strength").accessibilityHidden(true)
                Spacer()
                Slider(value: $model.reflection, in: 0...0.8, step: 0.05) { Text("Reflection strength") }.frame(maxWidth: 320)
            }
            Toggle("Sun compass", isOn: $model.showsCompass).tint(Self.on)
            if locationIsOff { Button("Allow location in iPhone Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) } }
        } header: { heading("Glass reflections") } footer: {
            note(locationIsOff ? "Location is off, so the sun is placed for the middle of the United States and may be in the wrong part of the sky."
                 : "The light follows the real sun, using the time, your approximate location and the way you hold the phone. None of it leaves this iPhone.")
        }
        .listRowBackground(Self.row)
    }

    #if DEBUG
    private var review: some View {
        Section {
            Picker("Warning sample", selection: Binding { model.warningSample } set: { model.show($0) }) {
                Text("None").tag(DriveSimulation.WarningSample?.none)
                Text("Coolant high").tag(DriveSimulation.WarningSample?.some(.coolant))
                Text("Low voltage").tag(DriveSimulation.WarningSample?.some(.voltage))
            }
        } header: { heading("Design review · test builds only") }
        .listRowBackground(Self.row)
    }
    #endif
}

/// Which dials one position turns through, and which it shows.
private struct SlotSettings: View {
    let stage: DialStage
    let slot: GaugeSlot

    var body: some View {
        let deck = stage.layout.deck(slot), isFull = deck.count == GaugeLayout.deckLimit
        Form {
            Section {
                Picker("Showing now", selection: Binding { stage.layout[slot] } set: { stage.place($0, in: slot) }) {
                    ForEach(deck, id: \.self) { Text($0.name).tag($0) }
                }
            }
            .listRowBackground(SettingsPanel.row)
            Section {
                ForEach(GaugeKind.allCases, id: \.self) { kind in
                    let isOn = deck.contains(kind)
                    Toggle(kind.name, isOn: Binding { isOn } set: { _ in stage.toggle(kind, in: slot) })
                        .tint(SettingsPanel.on)
                        .disabled(isOn ? deck.count == 1 : isFull)
                }
            } header: { heading("Swipe choices · \(deck.count) of \(GaugeLayout.deckLimit)") } footer: {
                note(isFull ? "Turn one off to choose another." : "Choose up to four. Swiping turns through them in the order you add them.")
            }
            .listRowBackground(SettingsPanel.row)
        }
        .scrollContentBackground(.hidden)
        .background(SettingsPanel.page)
        .navigationTitle(slot.name)
    }
}

extension GaugeSlot {
    static let settingsOrder: [GaugeSlot] = [.center, .left, .right, .miniLeft, .miniRight]
    var name: String {
        switch self {
        case .center: "Large center"
        case .left: "Medium left"
        case .right: "Medium right"
        case .miniLeft: "Small left"
        case .miniRight: "Small right"
        }
    }
}

/// The iPhone's own grey is hard to read on these backgrounds.
func heading(_ text: String) -> some View { Text(text).foregroundStyle(Luce.muted) }
func note(_ text: String) -> some View { Text(text).foregroundStyle(Luce.muted) }
