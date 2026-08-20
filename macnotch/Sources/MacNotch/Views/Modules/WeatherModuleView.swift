import SwiftUI

struct WeatherModuleView: View {
    @ObservedObject var manager: WeatherManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Weather", systemImage: "cloud.sun.fill")
                .font(.system(size: 11, weight: .semibold))

            if !manager.isAuthorized {
                Text("Grant Location access to show local weather.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            } else if manager.lastUpdated == nil {
                Text("Fetching weather…")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                current
                if !manager.snapshot.hourly.isEmpty {
                    hourly
                }
                if !manager.snapshot.daily.isEmpty {
                    daily
                }
            }
        }
    }

    private var current: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(Int(manager.snapshot.temperatureC.rounded()))°C")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
            Text("Feels like \(Int(manager.snapshot.feelsLikeC.rounded()))°C")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.6))
            HStack(spacing: 12) {
                metric("humidity", "\(manager.snapshot.humidityPercent)%")
                metric("wind.rounded", "\(Int(manager.snapshot.windSpeedKmh)) km/h")
                metric("gauge.medium", "\(Int(manager.snapshot.pressureHpa)) hPa")
                metric("sun.max", "UV \(Int(manager.snapshot.uvIndex))")
            }
        }
    }

    private func metric(_ symbol: String, _ value: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol).font(.system(size: 9))
            Text(value).font(.system(size: 9))
        }
        .foregroundStyle(.white.opacity(0.7))
    }

    private var hourly: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(manager.snapshot.hourly.prefix(8)) { hour in
                    VStack(spacing: 3) {
                        Text(hour.date.formatted(date: .omitted, time: .shortened)).font(.system(size: 8))
                        Text("\(Int(hour.temperatureC.rounded()))°").font(.system(size: 10, weight: .medium))
                        Text("\(hour.precipitationChance)%").font(.system(size: 8)).foregroundStyle(.white.opacity(0.5))
                    }
                }
            }
        }
    }

    private var daily: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(manager.snapshot.daily.prefix(7)) { day in
                HStack {
                    Text(day.date.formatted(.dateTime.weekday(.abbreviated))).font(.system(size: 9)).frame(width: 32, alignment: .leading)
                    Spacer()
                    Text("\(Int(day.lowC.rounded()))° / \(Int(day.highC.rounded()))°").font(.system(size: 9))
                }
                .foregroundStyle(.white.opacity(0.7))
            }
        }
    }
}
