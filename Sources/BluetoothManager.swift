import Foundation
import Combine
import CoreBluetooth

@MainActor
final class BluetoothManager: NSObject, ObservableObject {
    @Published private(set) var status = "Przygotowanie Bluetooth…"
    @Published private(set) var devices: [CBPeripheral] = []
    @Published private(set) var discoveredServices: [String] = []

    private var central: CBCentralManager!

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
        discoveredServices.removeAll()
        status = "Wyszukiwanie urządzeń BLE…"
        central.scanForPeripherals(withServices: nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    func stopScan() {
        central.stopScan()
        status = "Wyszukiwanie zatrzymane."
    }

    func connect(to peripheral: CBPeripheral) {
        status = "Łączenie z \(peripheral.name ?? "urządzeniem")…"
        central.stopScan()
        central.connect(peripheral, options: nil)
    }

    func disconnect(from peripheral: CBPeripheral) {
        central.cancelPeripheralConnection(peripheral)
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
            if !self.devices.contains(where: { $0.identifier == peripheral.identifier }) {
                self.devices.append(peripheral)
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager,
                                    didConnect peripheral: CBPeripheral) {
        Task { @MainActor in
            self.status = "Połączono z \(peripheral.name ?? "urządzeniem"). Odczyt usług BLE…"
            peripheral.delegate = self
            peripheral.discoverServices(nil)
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager,
                                    didFailToConnect peripheral: CBPeripheral,
                                    error: Error?) {
        Task { @MainActor in
            self.status = "Nie udało się połączyć: \(error?.localizedDescription ?? "brak szczegółów")."
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager,
                                    didDisconnectPeripheral peripheral: CBPeripheral,
                                    error: Error?) {
        Task { @MainActor in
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
            let count = service.characteristics?.count ?? 0
            self.status = "Usługi BLE: \(self.discoveredServices.count), charakterystyki w ostatniej usłudze: \(count)."
        }
    }
}
