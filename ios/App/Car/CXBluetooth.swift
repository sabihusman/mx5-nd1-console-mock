import CoreBluetooth

/// The Bluetooth link to an OBDLink CX, following the maker's notes for app developers.
/// It works on a queue of its own, so drawing the dashboard never holds up the car's messages.
final class CXBluetooth: NSObject, AdapterPipe {
    var onEvent: ((PipeEvent) -> Void)?
    private static let service = CBUUID(string: "FFF0"), fromAdapter = CBUUID(string: "FFF1"), toAdapter = CBUUID(string: "FFF2")
    private static let knownKey = "mx5-car-adapter"
    private let defaults: UserDefaults
    private let queue = DispatchQueue(label: "com.sabihusman.mx5console.car", qos: .userInteractive)
    // Everything below is used on the queue only.
    private var central: CBCentralManager?
    private var adapter: CBPeripheral?
    private var writer: CBCharacteristic?

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    /// The first call makes iOS ask for permission to use Bluetooth.
    func open() { queue.async { [self] in central = CBCentralManager(delegate: self, queue: queue) } }

    func close() {
        queue.async { [self] in
            guard let central else { return }
            if central.state == .poweredOn {
                central.stopScan()
                if let adapter { central.cancelPeripheralConnection(adapter) }
            }
            central.delegate = nil
            (self.central, adapter, writer) = (nil, nil, nil)
        }
    }

    /// Commands are short enough for one packet, and the next is only sent once the adapter has answered.
    func send(_ text: String) {
        queue.async { [self] in
            guard let adapter, let writer else { return }
            adapter.writeValue(Data(text.utf8), for: writer, type: .withResponse)
        }
    }

    private func report(_ event: PipeEvent) { DispatchQueue.main.async { [weak self] in self?.onEvent?(event) } }

    /// Goes straight to the adapter used last time, and searches by name as well in case that one is not here.
    private func find(_ central: CBCentralManager) {
        guard central.state == .poweredOn, writer == nil else { return }
        if adapter == nil, let id = defaults.string(forKey: Self.knownKey).flatMap(UUID.init),
           let known = central.retrievePeripherals(withIdentifiers: [id]).first {
            connect(known, central)
        }
        report(.searching)
        central.scanForPeripherals(withServices: nil)
    }

    private func connect(_ found: CBPeripheral, _ central: CBCentralManager) {
        adapter = found
        found.delegate = self
        central.connect(found)
    }
}

extension CXBluetooth: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn: find(central)
        case .unauthorized: report(.notAllowed)
        case .poweredOff, .unsupported:
            (adapter, writer) = (nil, nil)
            report(.bluetoothOff)
        default: break
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover found: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? found.name ?? ""
        guard name.localizedCaseInsensitiveContains("OBDLink") else { return }
        central.stopScan()
        guard found.identifier != adapter?.identifier else { return } // already on its way
        if let adapter { central.cancelPeripheralConnection(adapter) }
        connect(found, central)
    }

    func centralManager(_ central: CBCentralManager, didConnect found: CBPeripheral) {
        guard found == adapter else { return }
        central.stopScan()
        report(.connecting)
        found.discoverServices([Self.service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect lost: CBPeripheral, error: Error?) { drop(lost, central) }
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral lost: CBPeripheral, error: Error?) { drop(lost, central) }

    private func drop(_ lost: CBPeripheral, _ central: CBCentralManager) {
        guard lost == adapter else { return }
        (adapter, writer) = (nil, nil)
        report(.lost)
        find(central)
    }
}

extension CXBluetooth: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let service = peripheral.services?.first(where: { $0.uuid == Self.service }) else { return }
        peripheral.discoverCharacteristics([Self.fromAdapter, Self.toAdapter], for: service)
    }

    /// Asking for the adapter's text makes iOS offer to pair, the first time.
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for found in service.characteristics ?? [] where found.uuid == Self.fromAdapter { peripheral.setNotifyValue(true, for: found) }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral == adapter, characteristic.uuid == Self.fromAdapter else { return }
        guard error == nil, characteristic.isNotifying else { report(.notPaired); return }
        writer = characteristic.service?.characteristics?.first { $0.uuid == Self.toAdapter }
        defaults.set(peripheral.identifier.uuidString, forKey: Self.knownKey)
        if writer != nil { report(.ready) }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral == adapter, characteristic.uuid == Self.fromAdapter, let data = characteristic.value else { return }
        report(.received(data, at: uptime()))
    }
}
