import CoreLocation
import Foundation
import ServiceManagement
import SwiftUI

@MainActor
public final class WeatherStore: NSObject, ObservableObject {
    private enum Keys {
        static let location = "meteoam.selectedLocation"
        static let snapshot = "meteoam.cachedSnapshot"
        static let widgetSize = "meteoam.widgetSize"
        static let pinMode = "meteoam.pinMode"
        static let windUnit = "meteoam.windUnit"
        static let isLocked = "meteoam.isLocked"
        static let isWidgetVisible = "meteoam.isWidgetVisible"
        static let refreshMinutes = "meteoam.refreshMinutes"
        static let windowX = "meteoam.windowOriginX"
        static let windowY = "meteoam.windowOriginY"
    }

    @Published public var selectedLocation: SavedLocation {
        didSet {
            save(selectedLocation, forKey: Keys.location)
            Task { await refresh() }
        }
    }

    @Published public var snapshot: WeatherSnapshot? {
        didSet {
            if let snapshot {
                save(snapshot, forKey: Keys.snapshot)
            }
        }
    }

    @Published public var isLoading = false
    @Published public var errorMessage: String?

    @Published public var widgetSize: WidgetSize {
        didSet {
            UserDefaults.standard.set(widgetSize.rawValue, forKey: Keys.widgetSize)
            onLayoutPreferenceChanged?()
        }
    }

    @Published public var pinMode: WindowPinMode {
        didSet {
            UserDefaults.standard.set(pinMode.rawValue, forKey: Keys.pinMode)
            onWindowPreferenceChanged?()
        }
    }

    @Published public var windUnit: WindUnit {
        didSet {
            UserDefaults.standard.set(windUnit.rawValue, forKey: Keys.windUnit)
        }
    }

    @Published public var isLocked: Bool {
        didSet {
            UserDefaults.standard.set(isLocked, forKey: Keys.isLocked)
            onWindowPreferenceChanged?()
        }
    }

    @Published public var isWidgetVisible: Bool {
        didSet {
            UserDefaults.standard.set(isWidgetVisible, forKey: Keys.isWidgetVisible)
            onWindowPreferenceChanged?()
        }
    }

    @Published public var refreshMinutes: Int {
        didSet {
            UserDefaults.standard.set(refreshMinutes, forKey: Keys.refreshMinutes)
            restartAutoRefresh()
        }
    }

    @Published public var launchAtLogin: Bool = false
    @Published public var isLocating = false
    @Published public var showLocationPicker = false
    @Published public var isHoveringWidget = false

    public var onWindowPreferenceChanged: (() -> Void)?
    public var onLayoutPreferenceChanged: (() -> Void)?

    private let weatherService = MeteoAMService()
    private let geocodingService = GeocodingService()
    private var autoRefreshTask: Task<Void, Never>?
    private let locationManager = CLLocationManager()
    private var pendingLocationContinuation: CheckedContinuation<CLLocation, Error>?

    public override init() {
        let defaults = UserDefaults.standard
        let initialLocation = Self.load(SavedLocation.self, forKey: Keys.location) ?? .rome
        let initialSnapshot = Self.load(WeatherSnapshot.self, forKey: Keys.snapshot)
        let initialSize = WidgetSize(rawValue: defaults.string(forKey: Keys.widgetSize) ?? "") ?? .medium
        let initialPin = WindowPinMode(rawValue: defaults.string(forKey: Keys.pinMode) ?? "") ?? .desktop
        let initialWind = WindUnit(rawValue: defaults.string(forKey: Keys.windUnit) ?? "") ?? .kmh
        let initialLocked = defaults.bool(forKey: Keys.isLocked)
        let initialVisible = defaults.object(forKey: Keys.isWidgetVisible) == nil ? true : defaults.bool(forKey: Keys.isWidgetVisible)
        let storedInterval = defaults.integer(forKey: Keys.refreshMinutes)
        let initialInterval = [15, 30, 60].contains(storedInterval) ? storedInterval : 30

        self.selectedLocation = initialLocation
        self.snapshot = initialSnapshot
        self.widgetSize = initialSize
        self.pinMode = initialPin
        self.windUnit = initialWind
        self.isLocked = initialLocked
        self.isWidgetVisible = initialVisible
        self.refreshMinutes = initialInterval

        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer

        if #available(macOS 13.0, *) {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }

        restartAutoRefresh()
        Task { await refresh() }
    }

    public func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        let target = selectedLocation
        defer { isLoading = false }

        do {
            let result = try await weatherService.fetchWeather(for: target)
            if selectedLocation == target {
                snapshot = result
                errorMessage = nil
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func searchLocations(query: String) async -> [SavedLocation] {
        do {
            return try await geocodingService.search(query: query)
        } catch {
            return []
        }
    }

    public func selectCurrentLocation() async {
        guard !isLocating else { return }
        isLocating = true
        errorMessage = nil
        defer { isLocating = false }

        do {
            let status = locationManager.authorizationStatus
            if status == .denied || status == .restricted {
                errorMessage = "Autorizzazione posizione negata nelle Impostazioni di Sistema."
                return
            }

            if status == .notDetermined {
                locationManager.requestWhenInUseAuthorization()
            }

            let location = try await requestSingleLocation()
            let geocoder = CLGeocoder()
            let placemarks = try? await geocoder.reverseGeocodeLocation(location)
            let city = placemarks?.first?.locality ?? placemarks?.first?.subAdministrativeArea ?? "Posizione attuale"
            let region = placemarks?.first?.administrativeArea

            selectedLocation = SavedLocation(
                name: city,
                region: region,
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
        } catch {
            errorMessage = "Impossibile rilevare la posizione attuale."
        }
    }

    private func requestSingleLocation() async throws -> CLLocation {
        try await withCheckedThrowingContinuation { continuation in
            pendingLocationContinuation = continuation
            locationManager.requestLocation()
        }
    }

    public func toggleLaunchAtLogin() {
        guard #available(macOS 13.0, *) else { return }
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
                launchAtLogin = false
            } else {
                try SMAppService.mainApp.register()
                launchAtLogin = true
            }
        } catch {
            errorMessage = "Avvio al login disponibile solo dall'app firmata in /Applicazioni."
        }
    }

    public func savedWindowOrigin() -> CGPoint? {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: Keys.windowX) != nil,
              defaults.object(forKey: Keys.windowY) != nil else {
            return nil
        }
        return CGPoint(
            x: defaults.double(forKey: Keys.windowX),
            y: defaults.double(forKey: Keys.windowY)
        )
    }

    public func saveWindowOrigin(_ origin: CGPoint) {
        let defaults = UserDefaults.standard
        defaults.set(origin.x, forKey: Keys.windowX)
        defaults.set(origin.y, forKey: Keys.windowY)
    }

    private func restartAutoRefresh() {
        autoRefreshTask?.cancel()
        let seconds = max(300, refreshMinutes * 60)
        autoRefreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else { break }
                await self?.refresh()
            }
        }
    }

    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let encoded = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(encoded, forKey: key)
        }
    }

    private static func load<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

extension WeatherStore: CLLocationManagerDelegate {
    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let first = locations.first else { return }
        Task { @MainActor in
            self.pendingLocationContinuation?.resume(returning: first)
            self.pendingLocationContinuation = nil
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.pendingLocationContinuation?.resume(throwing: error)
            self.pendingLocationContinuation = nil
        }
    }
}
