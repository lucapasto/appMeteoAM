import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = WeatherStore()
    var windowController: WidgetWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        windowController = WidgetWindowController(store: store)
    }
}

@main
struct MeteoAMWidgetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView(
                store: appDelegate.store,
                openLocationPicker: { appDelegate.windowController?.openLocationPicker() },
                resetPosition: { appDelegate.windowController?.resetPosition() }
            )
        } label: {
            MenuBarLabelView(store: appDelegate.store)
        }
    }
}

private struct MenuBarLabelView: View {
    @ObservedObject var store: WeatherStore

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: symbolName)
            if let temp = store.snapshot?.current.temperatureC {
                Text("\(Int(temp.rounded()))°")
                    .monospacedDigit()
            }
        }
    }

    private var symbolName: String {
        guard let icon = store.snapshot?.current.iconCode else {
            return "cloud.sun"
        }
        return MeteoAMCondition.from(iconCode: icon).sfSymbol
    }
}

private struct MenuBarContentView: View {
    @ObservedObject var store: WeatherStore
    var openLocationPicker: () -> Void
    var resetPosition: () -> Void

    var body: some View {
        if let snapshot = store.snapshot {
            let cond = MeteoAMCondition.from(iconCode: snapshot.current.iconCode)
            Text("\(snapshot.location.name) · \(Int(snapshot.current.temperatureC.rounded()))° \(cond.label)")
            Text("Vento \(snapshot.current.formattedWind(unit: store.windUnit)) \(snapshot.current.windCardinal) · Umidità \(Int(snapshot.current.humidity.rounded()))% · \(Int(snapshot.current.pressureHPa.rounded())) hPa")
            Text("Modelli: \(snapshot.modelsSummary) · Agg. \(MeteoTheme.timeFormatter.string(from: snapshot.fetchedAt))")
        } else {
            Text("\(store.selectedLocation.name) · In attesa dati MeteoAM")
        }

        if let error = store.errorMessage {
            Text("Errore: \(error)")
        }

        Divider()

        Button("Aggiorna ora") {
            Task { await store.refresh() }
        }
        .keyboardShortcut("r")

        Button("Cambia località…") {
            openLocationPicker()
        }
        .keyboardShortcut("l")

        Button("Usa posizione attuale") {
            Task { await store.selectCurrentLocation() }
        }

        Divider()

        Toggle("Mostra widget sulla Scrivania", isOn: $store.isWidgetVisible)
        Toggle("Blocca posizione widget", isOn: $store.isLocked)

        Menu("Dimensione widget") {
            ForEach(WidgetSize.allCases) { size in
                Button {
                    store.widgetSize = size
                } label: {
                    if store.widgetSize == size {
                        Label(size.displayName, systemImage: "checkmark")
                    } else {
                        Text(size.displayName)
                    }
                }
            }
        }

        Menu("Livello finestra") {
            ForEach(WindowPinMode.allCases) { mode in
                Button {
                    store.pinMode = mode
                } label: {
                    if store.pinMode == mode {
                        Label(mode.displayName, systemImage: "checkmark")
                    } else {
                        Text(mode.displayName)
                    }
                }
            }
        }

        Menu("Unità vento") {
            ForEach(WindUnit.allCases) { unit in
                Button {
                    store.windUnit = unit
                } label: {
                    if store.windUnit == unit {
                        Label(unit.displayName, systemImage: "checkmark")
                    } else {
                        Text(unit.displayName)
                    }
                }
            }
        }

        Menu("Aggiornamento automatico") {
            ForEach([15, 30, 60], id: \.self) { minutes in
                Button {
                    store.refreshMinutes = minutes
                } label: {
                    if store.refreshMinutes == minutes {
                        Label("Ogni \(minutes) minuti", systemImage: "checkmark")
                    } else {
                        Text("Ogni \(minutes) minuti")
                    }
                }
            }
        }

        Button("Ripristina posizione widget") {
            resetPosition()
        }

        Divider()

        Toggle(
            "Avvia al login",
            isOn: Binding(
                get: { store.launchAtLogin },
                set: { _ in store.toggleLaunchAtLogin() }
            )
        )

        Button("Apri meteoam.it") {
            if let url = URL(string: "https://www.meteoam.it") {
                NSWorkspace.shared.open(url)
            }
        }

        Divider()

        Button("Esci da MeteoAM Widget") {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
