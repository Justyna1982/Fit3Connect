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

                if bluetooth.devices.isEmpty {
                    ContentUnavailableView(
                        "Brak urządzeń",
                        systemImage: "antenna.radiowaves.left.and.right",
                        description: Text("Włącz Bluetooth i zbliż opaskę do iPhone’a.")
                    )
                } else {
                    List(bluetooth.devices, id: \.identifier) { device in
                        Button {
                            bluetooth.connect(to: device)
                        } label: {
                            VStack(alignment: .leading) {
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

                Spacer()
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
