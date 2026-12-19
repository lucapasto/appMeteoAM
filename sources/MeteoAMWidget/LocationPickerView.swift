import SwiftUI

@MainActor
final class LocationPickerModel: ObservableObject {
    @Published var query = ""
    @Published var searchResults: [SavedLocation] = []
    @Published var isSearching = false
    private var searchTask: Task<Void, Never>?

    func scheduleSearch(for text: String, using store: WeatherStore) {
        searchTask?.cancel()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            searchResults = []
            isSearching = false
            return
        }
        isSearching = true
        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            let results = await store.searchLocations(query: trimmed)
            guard !Task.isCancelled else { return }
            searchResults = results
            isSearching = false
        }
    }

    func clear() {
        searchTask?.cancel()
        query = ""
        searchResults = []
        isSearching = false
    }
}

struct LocationPickerView: View {
    @ObservedObject var store: WeatherStore
    @ObservedObject var model: LocationPickerModel
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Località MeteoAM")
                        .font(.headline)
                    Text("Seleziona una città italiana o cerca per nome")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    Task {
                        await store.selectCurrentLocation()
                        if store.errorMessage == nil {
                            onClose()
                        }
                    }
                } label: {
                    if store.isLocating {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Posizione", systemImage: "location.fill")
                    }
                }
                .controlSize(.small)
                .disabled(store.isLocating)
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Cerca comune o città (es. Lecce, Trento, Napoli)…", text: $model.query)
                    .textFieldStyle(.plain)
                    .onChange(of: model.query) { _, newValue in
                        model.scheduleSearch(for: newValue, using: store)
                    }
                if !model.query.isEmpty {
                    Button {
                        model.clear()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            if model.isSearching {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Ricerca in corso…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 12)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    if !model.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        if model.searchResults.isEmpty && !model.isSearching {
                            Text("Nessun risultato per \"\(model.query)\".")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(model.searchResults) { loc in
                                locationRow(loc)
                            }
                        }
                    } else {
                        Text("Città principali")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.top, 2)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                            ForEach(SavedLocation.presetCities) { city in
                                Button {
                                    store.selectedLocation = city
                                    onClose()
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(city.name)
                                                .font(.system(size: 12.5, weight: .medium))
                                                .foregroundStyle(.primary)
                                            Text(city.displaySubtitle)
                                                .font(.system(size: 10))
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        if store.selectedLocation.name == city.name {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(.blue)
                                                .font(.system(size: 12))
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(
                                        store.selectedLocation.name == city.name
                                            ? Color.accentColor.opacity(0.14)
                                            : Color.primary.opacity(0.05),
                                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: 230)

            HStack {
                Text("Dati meteo: Servizio Meteorologico Aeronautica Militare")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Chiudi", action: onClose)
                    .controlSize(.small)
            }
        }
        .padding(16)
        .frame(width: 360)
    }

    private func locationRow(_ loc: SavedLocation) -> some View {
        Button {
            store.selectedLocation = loc
            onClose()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(loc.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.primary)
                    Text(loc.displaySubtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(String(format: "%.2f, %.2f", loc.latitude, loc.longitude))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
