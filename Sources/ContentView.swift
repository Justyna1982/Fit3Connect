import SwiftUI

struct ContentView: View {
    @StateObject private var bluetooth = BluetoothManager()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Image(systemName: "watch")
                        .font(.system(size: 46))
                        .foregroundStyle(.tint)

                    Text("Fit3 Connect")
                        .font(.largeTitle.bold())

                    Text(bluetooth.status)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)

                    HStack(spacing: 10) {
                        Button {
                            bluetooth.startScan()
                        } label: {
                            Label("Szukaj opaski", systemImage: "magnifyingglass")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)

                        Button {
                            bluetooth.stopScan()
                        } label: {
                            Image(systemName: "stop.fill")
                                .frame(minWidth: 42)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityLabel("Zatrzymaj wyszukiwanie")
                    }

                    if let name = bluetooth.connectedDeviceName {
                        GroupBox("Opaska połączona") {
                            VStack(alignment: .leading, spacing: 8) {
                                Label(name, systemImage: "watch.analog")
                                if let level = bluetooth.batteryLevel {
                                    Label("Bateria: \\(level)%", systemImage: level <= 20 ? "battery.25percent" : "battery.100percent")
                                } else {
                                    Text("Poziom baterii nie został udostępniony przez urządzenie.")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Button(role: .destructive) {
                            bluetooth.disconnect()
                        } label: {
                            Label("Rozłącz opaskę", systemImage: "xmark.circle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }

                    GroupBox("Urządzenia w pobliżu") {
                        if bluetooth.devices.isEmpty {
                            Text("Brak wykrytych urządzeń. Włącz Bluetooth i zbliż opaskę do iPhone’a.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 6)
                        } else {
                            ForEach(bluetooth.devices, id: \.identifier) { device in
                                Button {
                                    bluetooth.connect(to: device)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(device.name ?? "Nieznane urządzenie")
                                                .foregroundStyle(.primary)
                                            Text("\\(bluetooth.advertisedNames[device.identifier] ?? device.identifier.uuidString) · RSSI: \\(bluetooth.deviceRSSI[device.identifier].map(String.init) ?? "—") dBm")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "link")
                                    }
                                    .padding(.vertical, 5)
                                }
                                .buttonStyle(.plain)
                                Divider()
                            }
                        }
                    }

                    if !bluetooth.discoveredServices.isEmpty {
                        GroupBox("Usługi Bluetooth LE") {
                            VStack(alignment: .leading, spacing: 7) {
                                ForEach(bluetooth.discoveredServices, id: \.self) { service in
                                    Text(service)
                                        .font(.caption.monospaced())
                                        .textSelection(.enabled)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    if !bluetooth.discoveredCharacteristics.isEmpty {
                        GroupBox("Charakterystyki i dostępne funkcje") {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(Array(bluetooth.discoveredCharacteristics.enumerated()), id: \.offset) { _, item in
                                    Text(item)
                                        .font(.caption)
                                        .textSelection(.enabled)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    if !bluetooth.characteristicValues.isEmpty {
                        GroupBox("Odczytane surowe dane") {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(bluetooth.characteristicValues.keys.sorted(), id: \.self) { key in
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(key)
                                            .font(.caption.bold())
                                        Text(bluetooth.characteristicValues[key] ?? "—")
                                            .font(.caption.monospaced())
                                            .textSelection(.enabled)
                                    }
                                    Divider()
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    Text("To etap diagnostyczny BLE. Surowe dane nie są jeszcze krokami, tętnem ani snem. Protokół Galaxy Fit3 wymaga dalszego rozpoznania i testów na opasce.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
            .navigationTitle("Połączenie")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
