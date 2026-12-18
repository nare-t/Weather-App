import SwiftUI

struct WeatherDashboard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var temperatureSize = 76.0

    let weather: CurrentWeather
    let isExample: Bool
    let refresh: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            overview
            details
                .padding(.horizontal, 16)
                .padding(.top, -16)

            if isExample {
                Button("Use My Location", systemImage: "location", action: refresh)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .tint(.white)
                    .padding(.top, 16)
            } else if let url = URL(string: "https://openweathermap.org/") {
                Link("Weather data by OpenWeather", destination: url)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.72))
                    .padding(.top, 16)
            }
        }
        .padding(.bottom, 20)
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 26) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(weather.name.isEmpty ? "Your Location" : weather.name)
                        .font(.largeTitle.weight(.bold))
                        .accessibilityAddTraits(.isHeader)

                    if isExample {
                        Text("Sample weather")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                    } else if let observationTime = weather.observationTime {
                        Text("Updated \(observationTime.formatted(observationFormat))")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                Spacer(minLength: 0)
                if !isExample {
                    Button("Refresh Weather", systemImage: "arrow.clockwise", action: refresh)
                        .labelStyle(.iconOnly)
                        .frame(minWidth: 44, minHeight: 44)
                        .background(.white.opacity(0.12), in: .circle)
                        .tint(.white)
                }
            }

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 14) {
                    conditions
                    temperature
                }
            } else {
                HStack(alignment: .center, spacing: 16) {
                    conditions
                    Spacer(minLength: 0)
                    temperature
                        .layoutPriority(1)
                }
            }
        }
        .padding(.horizontal, 26)
        .padding(.top, 24)
        .padding(.bottom, 190)
        .frame(maxWidth: .infinity, minHeight: 450, alignment: .topLeading)
        .foregroundStyle(.white)
        .background { AraratSky(imageHeight: 316) }
    }

    private var conditions: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let condition = weather.weather.first {
                Image(systemName: condition.symbol)
                    .font(.system(size: 33, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .accessibilityHidden(true)
                Text(condition.title)
                    .font(.headline)
            }
            Text("Feels like \(celsius(weather.main.feelsLike))")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var temperature: some View {
        Text(celsius(weather.main.temp))
            .font(.system(size: temperatureSize, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.46)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Weather Now")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)

            let columnCount = dynamicTypeSize.isAccessibilitySize ? 1 : 2
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: columnCount), spacing: 18) {
                if let minimum = weather.main.tempMin {
                    metric("Min Temp", value: celsius(minimum), symbol: "thermometer.low", color: .blue)
                }
                if let maximum = weather.main.tempMax {
                    metric("Max Temp", value: celsius(maximum), symbol: "thermometer.high", color: .orange)
                }
                if let wind = weather.wind {
                    let speed = wind.speed.formatted(.number.precision(.fractionLength(0...1)).locale(.init(identifier: "en_US")))
                    metric("Wind Speed", value: "\(speed) m/s", symbol: "wind", color: .purple)
                }
                let humidity = (Double(weather.main.humidity) / 100).formatted(.percent.locale(.init(identifier: "en_US")))
                metric("Humidity", value: humidity, symbol: "humidity", color: .teal)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Color.armWeatherSky)
        .background(Color(red: 0.97, green: 0.97, blue: 1), in: .rect(cornerRadius: 26))
    }

    private var observationFormat: Date.FormatStyle {
        let timeZone = weather.utcOffset.flatMap(TimeZone.init(secondsFromGMT:)) ?? .current
        return Date.FormatStyle(date: .abbreviated, time: .shortened, locale: .init(identifier: "en_US"), timeZone: timeZone)
    }

    private func celsius(_ temperature: Double) -> String {
        let degrees = temperature.rounded()
        let number = (degrees == 0 ? 0 : degrees).formatted(.number.precision(.fractionLength(0)).locale(.init(identifier: "en_US")))
        return "\(number)°C"
    }

    private func metric(_ name: LocalizedStringKey, value: String, symbol: String, color: Color) -> some View {
        HStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.armWeatherSky)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.18), in: .rect(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(name)
                    .font(.caption)
                    .foregroundStyle(Color.armWeatherSky.opacity(0.76))
                Text(value)
                    .font(.body.weight(.semibold))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Yerevan") {
    ScrollView {
        WeatherDashboard(weather: .example, isExample: true, refresh: {})
    }
    .background(Color.armWeatherSky.ignoresSafeArea())
    .preferredColorScheme(.dark)
}
