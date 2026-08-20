import Foundation
import Combine
import CoreLocation

struct HourlyForecast: Identifiable {
    let id = UUID()
    let date: Date
    let temperatureC: Double
    let precipitationChance: Int
}

struct DailyForecast: Identifiable {
    let id = UUID()
    let date: Date
    let highC: Double
    let lowC: Double
    let sunrise: Date?
    let sunset: Date?
}

struct WeatherSnapshot {
    var temperatureC: Double = 0
    var feelsLikeC: Double = 0
    var humidityPercent: Int = 0
    var windSpeedKmh: Double = 0
    var pressureHpa: Double = 0
    var uvIndex: Double = 0
    var conditionCode: Int = 0
    var hourly: [HourlyForecast] = []
    var daily: [DailyForecast] = []
}

/// Live weather via Open-Meteo (open-meteo.com), a free public API that
/// needs no API key/account — unlike WeatherKit, which requires a paid
/// Apple Developer entitlement per app. This is the one module in MacNotch
/// that makes a network request; everything else stays fully offline.
final class WeatherManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var snapshot = WeatherSnapshot()
    @Published var isAuthorized = false
    @Published var lastUpdated: Date?

    private let locationManager = CLLocationManager()
    private var refreshTimer: Timer?

    func start() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyReduced
        locationManager.requestWhenInUseAuthorization()

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1800, repeats: true) { [weak self] _ in
            self?.requestLocationAndRefresh()
        }
    }

    func stop() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        isAuthorized = status == .authorizedAlways || status == .authorizedWhenInUse
        if isAuthorized {
            requestLocationAndRefresh()
        }
    }

    private func requestLocationAndRefresh() {
        locationManager.requestLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        fetchWeather(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        NSLog("MacNotch: location lookup failed: \(error.localizedDescription)")
    }

    private func fetchWeather(latitude: Double, longitude: Double) {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,surface_pressure,uv_index,weather_code"),
            URLQueryItem(name: "hourly", value: "temperature_2m,precipitation_probability"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,sunrise,sunset"),
            URLQueryItem(name: "forecast_days", value: "7"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        guard let url = components.url else { return }

        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            guard let self, let data, error == nil else { return }
            guard let parsed = try? WeatherManager.parse(data) else { return }
            DispatchQueue.main.async {
                self.snapshot = parsed
                self.lastUpdated = Date()
            }
        }.resume()
    }

    private static func parse(_ data: Data) throws -> WeatherSnapshot {
        struct Response: Decodable {
            struct Current: Decodable {
                let temperature_2m: Double
                let apparent_temperature: Double
                let relative_humidity_2m: Int
                let wind_speed_10m: Double
                let surface_pressure: Double
                let uv_index: Double
                let weather_code: Int
            }
            struct Hourly: Decodable {
                let time: [String]
                let temperature_2m: [Double]
                let precipitation_probability: [Int]
            }
            struct Daily: Decodable {
                let time: [String]
                let temperature_2m_max: [Double]
                let temperature_2m_min: [Double]
                let sunrise: [String]
                let sunset: [String]
            }
            let current: Current
            let hourly: Hourly
            let daily: Daily
        }

        let response = try JSONDecoder().decode(Response.self, from: data)
        // Open-Meteo returns local-time strings without a "Z" suffix.
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"

        var snapshot = WeatherSnapshot()
        snapshot.temperatureC = response.current.temperature_2m
        snapshot.feelsLikeC = response.current.apparent_temperature
        snapshot.humidityPercent = response.current.relative_humidity_2m
        snapshot.windSpeedKmh = response.current.wind_speed_10m
        snapshot.pressureHpa = response.current.surface_pressure
        snapshot.uvIndex = response.current.uv_index
        snapshot.conditionCode = response.current.weather_code

        let now = Date()
        snapshot.hourly = zip(response.hourly.time, zip(response.hourly.temperature_2m, response.hourly.precipitation_probability))
            .compactMap { timeString, values -> HourlyForecast? in
                guard let date = formatter.date(from: timeString), date >= now else { return nil }
                return HourlyForecast(date: date, temperatureC: values.0, precipitationChance: values.1)
            }
            .prefix(24)
            .map { $0 }

        let dayCount = response.daily.time.count
        snapshot.daily = (0..<dayCount).compactMap { index -> DailyForecast? in
            guard let date = formatter.date(from: response.daily.time[index] + "T00:00") else { return nil }
            return DailyForecast(
                date: date,
                highC: response.daily.temperature_2m_max[index],
                lowC: response.daily.temperature_2m_min[index],
                sunrise: formatter.date(from: response.daily.sunrise[index]),
                sunset: formatter.date(from: response.daily.sunset[index])
            )
        }

        return snapshot
    }
}
