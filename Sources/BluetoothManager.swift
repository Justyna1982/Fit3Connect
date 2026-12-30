import Foundation
import Combine
import CoreBluetooth

@MainActor
final class BluetoothManager: NSObject, ObservableObject {
    @Published private(set) var status = "Przygotowanie Bluetooth…"
    @Published private(set) var devices: [CBPeripheral] = []
    @Published private(set) var deviceRSSI: [UUID: Int] = [:]
    @Published private(set) var advertisedNames: [UUID: String] = [:]
    @Published private(set) var discoveredServices: [String] = []
    @Published private(set) var discoveredCharacteristics: [String] = []
    @Published private(set) var characteristicValues: [String: String] = [:]
    @Published private(set) var connectedDeviceName: String?
    @Published private(set) var batteryLevel: Int?

    private var central: CBCentralManager!
    private weak var connectedPeripheral: CBPeripheral?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func startScan() {
        guard central.state == .poweredOn else {
            status = "Włącz Bluetooth w Ustawieniach iPhone’a."
            return
        }
        devices.removeAll()
        deviceRSSI.removeAll()
        advertisedNames.removeAll()
        discoveredServices.removeAll()
        discoveredCharacteristics.removeAll()
        characteristicValues.removeAll()
        batteryLevel = nil
        status = "Wyszukiwanie urządzeń BLE…"
        central.scanForPeripherals(withServices: nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
    }

    func stopScan() {
        central.stopScan()
        if connectedPeripheral == nil {
            status = "Wyszukiwanie zatrzymane."
        }
    }

    func connect(to peripheral: CBPeripheral) {
        status = "Łączenie z \(peripheral.name ?? "urządzeniem")…"
        central.stopScan()
        if let old = connectedPeripheral, old != peripheral {
            central.cancelPeripheralConnection(old)
        }
        connectedPeripheral = peripheral
        discoveredServices.removeAll()
        discoveredCharacteristics.removeAll()
        characteristicValues.removeAll()
        batteryLevel = nil
        central.connect(peripheral, options: nil)
    }

    func disconnect() {
        guard let peripheral = connectedPeripheral else { return }
        central.cancelPeripheralConnection(peripheral)
    }

    private func propertyNames(_ properties: CBCharacteristicProperties) -> String {
        var names: [String] = []
        if properties.contains(.read) { names.append("odczyt") }
        if properties.contains(.write) { names.append("zapis") }
        if properties.contains(.writeWithoutResponse) { names.append("zapis bez potwierdzenia") }
        if properties.contains(.notify) { names.append("powiadomienia") }
        if properties.contains(.indicate) { names.append("wskazania") }
        if properties.contains(.broadcast) { names.append("rozgłaszanie") }
        return names.isEmpty ? "brak opisanych właściwości" : names.joined(separator: ", ")
    }

    private func hex(_ data: Data) -> String {
        data.map { String(format: "%02X", $0) }.joined(separator: " ")
    }

    private func characteristicKey(_ characteristic: CBCharacteristic) -> String {
        let serviceID = characteristic.service?.uuid.uuidString ?? "Nieznana usługa"
        return "\(serviceID) / \(characteristic.uuid.uuidString)"
    }
}

extension BluetoothManager: CBCentralManagerDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        Task { @MainActor in
            switch central.state {
            case .poweredOn:
                self.status = "Bluetooth gotowy. Naciśnij „Szukaj opaski”."
            case .poweredOff:
                self.status = "Bluetooth jest wyłączony."
            case .unauthorized:
                self.status = "Brak uprawnień do Bluetooth."
            case .unsupported:
                self.status = "To urządzenie nie obsługuje BLE."
            case .resetting:
                self.status = "Bluetooth uruchamia się ponownie…"
            case .unknown:
                self.status = "Sprawdzanie stanu Bluetooth…"
            @unknown default:
                self.status = "Nieznany stan Bluetooth."
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager,
                                    didDiscover peripheral: CBPeripheral,
                                    advertisementData: [String: Any],
                                    rssi RSSI: NSNumber) {
        Task { @MainActor in
            let id = peripheral.identifier
            self.deviceRSSI[id] = RSSI.intValue
            if let localName = advertisementData[CBAdvertisementDataLocalNameKey] as? String {
                self.advertisedNames[id] = localName
            }
            if !self.devices.contains(where: { $0.identifier == id }) {
                self.devices.append(peripheral)
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager,
                                    didConnect peripheral: CBPeripheral) {
        Task { @MainActor in
            self.connectedPeripheral = peripheral
            self.connectedDeviceName = peripheral.name ?? "Galaxy Fit3 / urządzenie BLE"
            self.status = "Połączono z \(peripheral.name ?? "urządzeniem"). Odczyt usług BLE…"
            peripheral.delegate = self
            peripheral.discoverServices(nil)
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager,
                                    didFailToConnect peripheral: CBPeripheral,
                                    error: Error?) {
        Task { @MainActor in
            self.connectedPeripheral = nil
            self.connectedDeviceName = nil
            self.status = "Nie udało się połączyć: \(error?.localizedDescription ?? "brak szczegółów")."
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager,
                                    didDisconnectPeripheral peripheral: CBPeripheral,
                                    error: Error?) {
        Task { @MainActor in
            self.connectedPeripheral = nil
            self.connectedDeviceName = nil
            if let error {
                self.status = "Rozłączono: \(error.localizedDescription)"
            } else {
                self.status = "Rozłączono z urządzeniem."
            }
        }
    }
}

extension BluetoothManager: CBPeripheralDelegate {
    nonisolated func peripheral(_ peripheral: CBPeripheral,
                                didDiscoverServices error: Error?) {
        Task { @MainActor in
            if let error {
                self.status = "Nie udało się odczytać usług: \(error.localizedDescription)"
                return
            }
            let services = peripheral.services ?? []
            self.discoveredServices = services.map { $0.uuid.uuidString }
            self.status = services.isEmpty
                ? "Połączono, ale urządzenie nie udostępniło usług BLE."
                : "Połączono. Znaleziono usług: \(services.count)."
            for service in services {
                peripheral.discoverCharacteristics(nil, for: service)
            }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral,
                                didDiscoverCharacteristicsFor service: CBService,
                                error: Error?) {
        Task { @MainActor in
            if let error {
                self.status = "Błąd odczytu charakterystyk: \(error.localizedDescription)"
                return
            }
            for characteristic in service.characteristics ?? [] {
                let key = "\(service.uuid.uuidString) / \(characteristic.uuid.uuidString)"
                self.discoveredCharacteristics.append("\(key) — \(self.propertyNames(characteristic.properties))")
                if characteristic.properties.contains(.read) {
                    peripheral.readValue(for: characteristic)
                }
                if characteristic.properties.contains(.notify) || characteristic.properties.contains(.indicate) {
                    peripheral.setNotifyValue(true, for: characteristic)
                }
            }
            self.status = "Usługi BLE: \(self.discoveredServices.count), wykryte charakterystyki: \(self.discoveredCharacteristics.count)."
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral,
                                didUpdateNotificationStateFor characteristic: CBCharacteristic,
                                error: Error?) {
        Task { @MainActor in
            let key = self.characteristicKey(characteristic)
            if let error {
                self.characteristicValues[key] = "Nie udało się włączyć powiadomień: \(error.localizedDescription)"
            } else {
                let state = characteristic.isNotifying ? "Powiadomienia BLE aktywne" : "Powiadomienia BLE nieaktywne"
                self.characteristicValues[key] = state
            }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral,
                                didUpdateValueFor characteristic: CBCharacteristic,
                                error: Error?) {
        Task { @MainActor in
            let key = self.characteristicKey(characteristic)
            if let error {
                self.characteristicValues[key] = "Błąd odczytu: \(error.localizedDescription)"
            } else if let data = characteristic.value {
                self.characteristicValues[key] = self.hex(data)
                if characteristic.uuid == CBUUID(string: "2A19"), let level = data.first {
                    self.batteryLevel = min(100, Int(level))
                }
            } else {
                self.characteristicValues[key] = "Brak danych"
            }
        }
    }
}
