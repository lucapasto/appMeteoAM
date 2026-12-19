import SwiftUI

struct WidgetRootView: View {
    @ObservedObject var store: WeatherStore
    var openLocationPicker: () -> Void

    private var activePalette: MeteoAMCondition.SkyPalette {
        guard let icon = store.snapshot?.current.iconCode else {
            return .clearDay
        }
        return MeteoAMCondition.from(iconCode: icon).palette
    }

    var body: some View {
        let size = store.widgetSize.dimensions
        ZStack(alignment: .topTrailing) {
            ZStack {
                MeteoTheme.backgroundGradient(for: activePalette)
                    .opacity(0.90)

                // Soft glass sheen overlay
                LinearGradient(
                    colors: [Color.white.opacity(0.18), Color.clear, Color.black.opacity(0.12)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                if let snapshot = store.snapshot {
                    switch store.widgetSize {
                    case .small:
                        SmallWidgetView(snapshot: snapshot, windUnit: store.windUnit)
                    case .medium:
                        MediumWidgetView(snapshot: snapshot, windUnit: store.windUnit)
                    case .large:
                        LargeWidgetView(snapshot: snapshot, windUnit: store.windUnit)
                    }
                } else {
                    PlaceholderWidgetView(
                        locationName: store.selectedLocation.name,
                        isLoading: store.isLoading,
                        errorMessage: store.errorMessage,
                        onRetry: { Task { await store.refresh() } }
                    )
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.38), Color.white.opacity(0.10)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.28), radius: 14, x: 0, y: 6)

            // Subtle hover controls
            if store.isHoveringWidget {
                HoverControlsBar(
                    store: store,
                    openLocationPicker: openLocationPicker
                )
                .padding(10)
                .transition(.opacity.combined(with: .scale(scale: 0.94)))
            }
        }
        .padding(14)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.16)) {
                store.isHoveringWidget = hovering
            }
        }
        .contextMenu {
            widgetContextMenu
        }
    }

    @ViewBuilder
    private var widgetContextMenu: some View {
        Button("Aggiorna ora") {
            Task { await store.refresh() }
        }
        Button("Cambia località…") {
            openLocationPicker()
        }
        Divider()
        Menu("Dimensione widget") {
            ForEach(WidgetSize.allCases) { size in
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        store.widgetSize = size
                    }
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
        Divider()
        Button(store.isLocked ? "Sblocca posizione" : "Blocca posizione") {
            store.isLocked.toggle()
        }
        Button("Apri meteoam.it") {
            if let url = URL(string: "https://www.meteoam.it") {
                NSWorkspace.shared.open(url)
            }
        }
        Divider()
        Button("Nascondi widget") {
            store.isWidgetVisible = false
        }
        Button("Esci da MeteoAM Widget") {
            NSApp.terminate(nil)
        }
    }
}

private struct HoverControlsBar: View {
    @ObservedObject var store: WeatherStore
    var openLocationPicker: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            hoverButton(systemImage: "magnifyingglass", help: "Cambia località") {
                openLocationPicker()
            }
            hoverButton(
                systemImage: store.isLoading ? "arrow.trianglehead.2.clockwise.rotate.90" : "arrow.clockwise",
                help: "Aggiorna ora"
            ) {
                Task { await store.refresh() }
            }
            hoverButton(
                systemImage: store.widgetSize == .small ? "rectangle.split.2x1" : (store.widgetSize == .medium ? "rectangle.portrait" : "square"),
                help: "Cambia dimensione"
            ) {
                let all = WidgetSize.allCases
                if let idx = all.firstIndex(of: store.widgetSize) {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        store.widgetSize = all[(idx + 1) % all.count]
                    }
                }
            }
            hoverButton(
                systemImage: store.isLocked ? "lock.fill" : "lock.open",
                help: store.isLocked ? "Sblocca posizione" : "Blocca posizione"
            ) {
                store.isLocked.toggle()
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(.black.opacity(0.32), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 0.5))
    }

    private func hoverButton(systemImage: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

// MARK: - AM Badge

private struct AMBadge: View {
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "airplane")
                .font(.system(size: compact ? 7.5 : 8.5, weight: .bold))
                .foregroundStyle(MeteoTheme.amGold)
            Text(compact ? "AM" : "METEO AM")
                .font(.system(size: compact ? 8 : 8.5, weight: .bold, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(.white.opacity(0.88))
        }
        .padding(.horizontal, compact ? 5 : 6)
        .padding(.vertical, 2)
        .background(.white.opacity(0.14), in: Capsule())
    }
}

// MARK: - Small Widget (184 x 184)

private struct SmallWidgetView: View {
    let snapshot: WeatherSnapshot
    let windUnit: WindUnit

    var body: some View {
        let condition = MeteoAMCondition.from(iconCode: snapshot.current.iconCode)

        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                Text(snapshot.location.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Spacer(minLength: 4)
                AMBadge(compact: true)
            }

            Text("\(Int(snapshot.current.temperatureC.rounded()))°")
                .font(.system(size: 50, weight: .light, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.top, -2)

            Spacer(minLength: 6)

            Image(systemName: condition.sfSymbol)
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 22))
                .shadow(color: .black.opacity(0.2), radius: 2, y: 1)

            Text(condition.label)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.95))
                .lineLimit(1)
                .padding(.top, 2)

            HStack(spacing: 6) {
                if let today = snapshot.todayDaily {
                    Text("M:\(Int(today.maxC.rounded()))°  m:\(Int(today.minC.rounded()))°")
                        .font(.system(size: 11.5, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.82))
                }
                Spacer(minLength: 0)
                if snapshot.current.precipitationProbability > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "drop.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(MeteoTheme.rainBlue)
                        Text("\(snapshot.current.precipitationProbability)%")
                            .font(.system(size: 11, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(MeteoTheme.rainBlue)
                    }
                }
            }
            .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Medium Widget (376 x 184)

private struct MediumWidgetView: View {
    let snapshot: WeatherSnapshot
    let windUnit: WindUnit

    var body: some View {
        let condition = MeteoAMCondition.from(iconCode: snapshot.current.iconCode)
        let hours = Array(snapshot.hourly.prefix(6))

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                // Left summary
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(snapshot.location.name)
                            .font(.system(size: 15.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        AMBadge(compact: true)
                    }

                    Text("\(Int(snapshot.current.temperatureC.rounded()))°")
                        .font(.system(size: 46, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.top, -4)
                }

                Spacer(minLength: 8)

                // Right condition summary
                VStack(alignment: .trailing, spacing: 3) {
                    Image(systemName: condition.sfSymbol)
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 24))
                        .shadow(color: .black.opacity(0.22), radius: 2, y: 1)

                    Text(condition.label)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.95))
                        .lineLimit(1)

                    HStack(spacing: 8) {
                        if let today = snapshot.todayDaily {
                            Text("Max \(Int(today.maxC.rounded()))° · Min \(Int(today.minC.rounded()))°")
                                .font(.system(size: 11, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.80))
                        }
                    }
                }
            }

            Divider().overlay(Color.white.opacity(0.18))

            // Hourly strip
            HStack(spacing: 0) {
                ForEach(Array(hours.enumerated()), id: \.element.id) { index, item in
                    let itemCond = MeteoAMCondition.from(iconCode: item.iconCode)
                    VStack(spacing: 4) {
                        Text(index == 0 ? "Ora" : MeteoTheme.hourFormatter.string(from: item.date))
                            .font(.system(size: 11, weight: index == 0 ? .bold : .medium))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(index == 0 ? 1.0 : 0.78))

                        Image(systemName: itemCond.sfSymbol)
                            .symbolRenderingMode(.multicolor)
                            .font(.system(size: 15))
                            .frame(height: 18)

                        Text("\(Int(item.temperatureC.rounded()))°")
                            .font(.system(size: 12.5, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white)

                        Text(item.precipitationProbability >= 15 ? "\(item.precipitationProbability)%" : " ")
                            .font(.system(size: 9.5, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(MeteoTheme.rainBlue)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            HStack(spacing: 10) {
                Label(snapshot.current.formattedWind(unit: windUnit) + " " + snapshot.current.windCardinal, systemImage: "wind")
                Label("\(Int(snapshot.current.humidity.rounded()))%", systemImage: "humidity")
                Label("\(Int(snapshot.current.pressureHPa.rounded())) hPa", systemImage: "gauge.with.dots.needle.33percent")
                Spacer()
                Text(MeteoTheme.timeFormatter.string(from: snapshot.fetchedAt))
                    .monospacedDigit()
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.white.opacity(0.72))
            .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Large Widget (376 x 392)

private struct LargeWidgetView: View {
    let snapshot: WeatherSnapshot
    let windUnit: WindUnit

    var body: some View {
        let condition = MeteoAMCondition.from(iconCode: snapshot.current.iconCode)
        let hours = Array(snapshot.hourly.prefix(7))
        let days = Array(snapshot.daily.prefix(5))
        let overallMin = days.map(\.minC).min() ?? 0
        let overallMax = days.map(\.maxC).max() ?? 1

        VStack(alignment: .leading, spacing: 11) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(snapshot.location.name)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        AMBadge()
                    }
                    if let elevation = snapshot.elevationMeters {
                        Text("Quota \(elevation) m · \(snapshot.location.displaySubtitle)")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.72))
                            .lineLimit(1)
                    }
                    Text("\(Int(snapshot.current.temperatureC.rounded()))°")
                        .font(.system(size: 54, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.top, -4)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Image(systemName: condition.sfSymbol)
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 32))
                        .shadow(color: .black.opacity(0.22), radius: 3, y: 1)

                    Text(condition.label)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(.white)

                    if let today = snapshot.todayDaily {
                        Text("M:\(Int(today.maxC.rounded()))°  m:\(Int(today.minC.rounded()))°")
                            .font(.system(size: 12, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.84))
                    }
                }
            }

            // Metrics strip
            HStack(spacing: 6) {
                metricPill(
                    icon: "wind",
                    title: "VENTO",
                    value: snapshot.current.formattedWind(unit: windUnit),
                    subtitle: snapshot.current.windCardinal
                )
                metricPill(
                    icon: "humidity",
                    title: "UMIDITÀ",
                    value: "\(Int(snapshot.current.humidity.rounded()))%",
                    subtitle: "Relativa"
                )
                metricPill(
                    icon: "gauge.medium",
                    title: "PRESSIONE",
                    value: "\(Int(snapshot.current.pressureHPa.rounded()))",
                    subtitle: "hPa"
                )
                metricPill(
                    icon: "drop.fill",
                    title: "PIOGGIA",
                    value: "\(snapshot.current.precipitationProbability)%",
                    subtitle: "Probabilità"
                )
            }

            // Hourly row
            VStack(alignment: .leading, spacing: 6) {
                Text("PROSSIME ORE")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.65))

                HStack(spacing: 0) {
                    ForEach(Array(hours.enumerated()), id: \.element.id) { index, item in
                        let c = MeteoAMCondition.from(iconCode: item.iconCode)
                        VStack(spacing: 4) {
                            Text(index == 0 ? "Ora" : MeteoTheme.hourFormatter.string(from: item.date))
                                .font(.system(size: 10.5, weight: index == 0 ? .bold : .medium))
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(index == 0 ? 1 : 0.78))
                            Image(systemName: c.sfSymbol)
                                .symbolRenderingMode(.multicolor)
                                .font(.system(size: 14))
                                .frame(height: 17)
                            Text("\(Int(item.temperatureC.rounded()))°")
                                .font(.system(size: 12, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                            Text(item.precipitationProbability >= 15 ? "\(item.precipitationProbability)%" : " ")
                                .font(.system(size: 9, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(MeteoTheme.rainBlue)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            // Daily forecast rows
            VStack(alignment: .leading, spacing: 5) {
                Text("PREVISIONI GIORNALIERE")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.65))

                ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                    DailyForecastRow(
                        day: day,
                        isToday: index == 0,
                        overallMin: overallMin,
                        overallMax: overallMax
                    )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Spacer(minLength: 0)

            // Footer
            HStack {
                Text(snapshot.modelsSummary)
                Spacer()
                Text("Agg. \(MeteoTheme.timeFormatter.string(from: snapshot.fetchedAt)) · Aeronautica Militare")
            }
            .font(.system(size: 9.5, weight: .medium))
            .foregroundStyle(.white.opacity(0.62))
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func metricPill(icon: String, title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(icon == "drop.fill" ? MeteoTheme.rainBlue : .white.opacity(0.68))
                Text(title)
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.4)
                    .foregroundStyle(.white.opacity(0.65))
            }
            Text(value)
                .font(.system(size: 13.5, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
            Text(subtitle)
                .font(.system(size: 9.5))
                .foregroundStyle(.white.opacity(0.68))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct DailyForecastRow: View {
    let day: DailyForecastItem
    let isToday: Bool
    let overallMin: Double
    let overallMax: Double

    var body: some View {
        let condition = MeteoAMCondition.from(iconCode: day.iconCode)
        let span = max(1, overallMax - overallMin)
        let lowFraction = (day.minC - overallMin) / span
        let highFraction = (day.maxC - overallMin) / span

        HStack(spacing: 8) {
            Text(isToday ? "Oggi" : MeteoTheme.weekdayFormatter.string(from: day.date).capitalized)
                .font(.system(size: 12, weight: isToday ? .semibold : .medium))
                .foregroundStyle(.white)
                .frame(width: 40, alignment: .leading)

            HStack(spacing: 3) {
                Image(systemName: condition.sfSymbol)
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 14))
                    .frame(width: 18)
                if let pop = day.maxPrecipitationProbability, pop >= 20 {
                    Text("\(pop)%")
                        .font(.system(size: 9.5, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(MeteoTheme.rainBlue)
                        .frame(width: 26, alignment: .leading)
                } else {
                    Spacer().frame(width: 26)
                }
            }

            Text("\(Int(day.minC.rounded()))°")
                .font(.system(size: 11.5, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.72))
                .frame(width: 26, alignment: .trailing)

            GeometryReader { geo in
                let width = geo.size.width
                let startX = max(0, width * lowFraction)
                let barWidth = max(6, width * (highFraction - lowFraction))
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.black.opacity(0.22))
                        .frame(height: 5)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    MeteoTheme.temperatureBarColor(for: day.minC),
                                    MeteoTheme.temperatureBarColor(for: day.maxC)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: barWidth, height: 5)
                        .offset(x: startX)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 12)

            Text("\(Int(day.maxC.rounded()))°")
                .font(.system(size: 11.5, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .frame(width: 26, alignment: .trailing)
        }
        .frame(height: 20)
    }
}

// MARK: - Loading / Error Placeholder

private struct PlaceholderWidgetView: View {
    let locationName: String
    let isLoading: Bool
    let errorMessage: String?
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            AMBadge()
            Text(locationName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
            if isLoading {
                ProgressView()
                    .controlSize(.small)
                    .colorScheme(.dark)
                Text("Caricamento dati MeteoAM…")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.8))
            } else if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.88))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                Button("Riprova", action: onRetry)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            }
        }
        .padding(16)
    }
}
