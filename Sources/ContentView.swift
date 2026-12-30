import SwiftUI

struct ContentView: View {
    @StateObject private var bluetooth = BluetoothManager()

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "watch")
                    .font(.system(size: 48))
                    .foregroundStyle(.tint)

                Text("Fit3 Connect")
                    .font(.largeTitle.bold())

                Text(bluetooth.status)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)

                Button {
                    bluetooth.startScan()
                } label: {
                    Label("Szukaj opaski", systemImage: "magnifyingglass")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button("Zatrzymaj wyszukiwanie") {
                    bluetooth.stopScan()
                }
                .buttonStyle(.bordered)

                if bluetooth.devices.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.title)
                            .foregroundStyle(.secondary)
                        Text("Brak wykrytych urządzeń")
                            .font(.headline)
                        Text("Włącz Bluetooth i zbliż opaskę do iPhone’a.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                } else {
                    List(bluetooth.devices, id: \.identifier) { device in
                        Button {
                            bluetooth.connect(to: device)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(device.name ?? "Nieznane urządzenie")
                                    .foregroundStyle(.primary)
                                Text(device.identifier.uuidString)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .listStyle(.plain)
                }

                if !bluetooth.discoveredServices.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Wykryte usługi BLE")
                            .font(.headline)
                        ForEach(bluetooth.discoveredServices, id: \.self) { service in
                            Text(service)
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Spacer(minLength: 4)
                Text("Projekt eksperymentalny. Zgodność z Galaxy Fit3 nie jest jeszcze potwierdzona.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .navigationTitle("Połączenie")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
