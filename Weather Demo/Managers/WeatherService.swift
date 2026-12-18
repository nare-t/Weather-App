import CoreLocation
import Foundation

struct CurrentWeather: Decodable {
    struct Conditions: Decodable {
        let id: Int
        let icon: String
        let description: String?

        var title: String {
            guard let description, let first = description.first else { return "Current conditions" }
            return first.uppercased() + description.dropFirst()
        }

        var symbol: String {
            let night = icon.hasSuffix("n")
            return switch id {
            case 200..<300: "cloud.bolt.rain.fill"
            case 300..<400: "cloud.drizzle.fill"
            case 511: "cloud.sleet.fill"
            case 500..<600: "cloud.rain.fill"
            case 600..<700: "cloud.snow.fill"
            case 771, 781: "wind"
            case 700..<800: "cloud.fog.fill"
            case 800: night ? "moon.stars.fill" : "sun.max.fill"
            case 801, 802: night ? "cloud.moon.fill" : "cloud.sun.fill"
            case 803, 804: "cloud.fill"
            default: "cloud.fill"
            }
        }
    }

    struct Measurements: Decodable {
        let temp: Double
        let feelsLike: Double
        let tempMin: Double?
        let tempMax: Double?
        let humidity: Int

        enum CodingKeys: String, CodingKey {
            case temp, humidity
            case feelsLike = "feels_like"
            case tempMin = "temp_min"
            case tempMax = "temp_max"
        }
    }

    struct Wind: Decodable {
        let speed: Double
    }

    let name: String
    let weather: [Conditions]
    let main: Measurements
    let wind: Wind?
    let observationTime: Date?
    let utcOffset: Int?

    enum CodingKeys: String, CodingKey {
        case name, weather, main, wind
        case observationTime = "dt"
        case utcOffset = "timezone"
    }

    static let example = CurrentWeather(
        name: "Yerevan",
        weather: [.init(id: 801, icon: "02d", description: "partly cloudy")],
        main: .init(temp: 12, feelsLike: 10, tempMin: 9, tempMax: 14, humidity: 56),
        wind: .init(speed: 3.2),
        observationTime: nil,
        utcOffset: nil
    )
}

struct WeatherService {
    enum Failure: LocalizedError {
        case unauthorized
        case rateLimited
        case unavailable
        case invalidData

        var errorDescription: String? {
            switch self {
            case .unauthorized:
                "OpenWeather could not authorize the request. Try again later."
            case .rateLimited:
                "OpenWeather's request limit was reached. Try again later."
            case .unavailable:
                "OpenWeather is unavailable right now. Try again."
            case .invalidData:
                "The weather data could not be read. Try again."
            }
        }
    }

    private static let weatherSession = URLSession(configuration: .ephemeral)
    private let session: URLSession

    init(session: URLSession? = nil) {
        self.session = session ?? Self.weatherSession
    }

    func currentWeather(at coordinate: CLLocationCoordinate2D, apiKey: String) async throws -> CurrentWeather {
        var endpoint = URLComponents()
        endpoint.scheme = "https"
        endpoint.host = "api.openweathermap.org"
        endpoint.path = "/data/2.5/weather"
        endpoint.queryItems = [
            URLQueryItem(name: "lat", value: String(coordinate.latitude)),
            URLQueryItem(name: "lon", value: String(coordinate.longitude)),
            URLQueryItem(name: "units", value: "metric"),
            URLQueryItem(name: "lang", value: "en"),
            URLQueryItem(name: "appid", value: apiKey)
        ]
        guard let url = endpoint.url else { throw Failure.unavailable }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.timeoutInterval = 20
        let (data, response) = try await session.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200:
            do {
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .secondsSince1970
                return try decoder.decode(CurrentWeather.self, from: data)
            } catch {
                throw Failure.invalidData
            }
        case 401, 403:
            throw Failure.unauthorized
        case 429:
            throw Failure.rateLimited
        default:
            throw Failure.unavailable
        }
    }
}
