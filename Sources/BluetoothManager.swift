import Foundation
import Combine
import CoreBluetooth

@MainActor
final class BluetoothManager: NSObject, ObservableObject {
    @Published private(set) var status = "Przygotowanie Bluetooth…"
    @Published private(set) var devices: [CBPeripheral] = []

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
        status = "Wyszukiwanie urządzeń BLE…"
        central.scanForPeripherals(withServices: nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    func connect(to peripheral: CBPeripheral) {
        status = "Łączenie z \(peripheral.name ?? "urządzeniem")…"
        central.stopScan()
        central.connect(peripheral, options: nil)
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
            self.status = "Połączono z \(peripheral.name ?? "urządzeniem")."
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
}
