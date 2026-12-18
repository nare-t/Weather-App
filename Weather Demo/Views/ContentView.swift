import SwiftUI
import UIKit

struct ContentView: View {
    private enum Phase {
        case welcome
        case locating
        case loading
        case weather(CurrentWeather, isExample: Bool)
        case failed(Problem)
    }

    private enum Problem {
        case notConfigured
        case location(LocationManager.Failure)
        case weather(WeatherService.Failure)
        case connection

        var message: String {
            switch self {
            case .notConfigured: "Live weather is not set up on this device yet."
            case .location(let failure): failure.localizedDescription
            case .weather(let failure): failure.localizedDescription
            case .connection: "Check your internet connection and try again."
            }
        }
    }

    @Environment(\.openURL) private var openURL
    @State private var locationManager = LocationManager()
    @State private var apiKey: String?
    @State private var phase = Phase.welcome

    private var isBusy: Bool {
        switch phase {
        case .locating, .loading: true
        default: false
        }
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                Group {
                    switch phase {
                    case .weather(let weather, let isExample):
                        WeatherDashboard(weather: weather, isExample: isExample, refresh: showLiveWeather)
                    default:
                        intro
                            .padding(28)
                            .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                            .background {
                                AraratSky(imageHeight: min(520, geometry.size.height * 0.64))
                            }
                    }
                }
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color.armWeatherSky.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .task {
            if let developerKey = WeatherAPIKey.configureForDevelopment() {
                apiKey = developerKey
                return
            }
            apiKey = WeatherAPIKey.load()
            if case .welcome = phase, let apiKey, locationManager.isAuthorized {
                await loadWeather(using: apiKey)
            }
        }
    }

    private var intro: some View {
        VStack(spacing: 20) {
            switch phase {
            case .welcome:
                Image(systemName: "location.circle")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)
                heading("Welcome to ArmWeather", detail: "Share your location to see the weather near you.")
                Button("Share My Location", systemImage: "location.fill", action: showLiveWeather)
                    .buttonStyle(WeatherActionStyle())
                exampleButton
            case .locating:
                ProgressView("Finding your location…")
            case .loading:
                ProgressView("Loading the weather…")
            case .failed(let problem):
                heading("Weather Unavailable", detail: problem.message)
                switch problem {
                case .location(.permissionDenied):
                    Button("Open Settings", systemImage: "gear") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    }
                    .buttonStyle(WeatherActionStyle())
                    Button("Try Again", action: showLiveWeather)
                        .buttonStyle(.bordered)
                case .notConfigured:
                    EmptyView()
                default:
                    Button("Try Again", systemImage: "arrow.clockwise", action: showLiveWeather)
                        .buttonStyle(WeatherActionStyle())
                }
                exampleButton
            case .weather:
                EmptyView()
            }
        }
        .frame(maxWidth: 350)
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .tint(.white)
    }

    private func heading(_ title: LocalizedStringKey, detail: String) -> some View {
        VStack(spacing: 10) {
            Text(title)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .foregroundStyle(.white.opacity(0.84))
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var exampleButton: some View {
        Button("View Sample") {
            phase = .weather(.example, isExample: true)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }

    private func showLiveWeather() {
        guard let apiKey else {
            phase = .failed(.notConfigured)
            return
        }
        Task { await loadWeather(using: apiKey) }
    }

    private func loadWeather(using key: String) async {
        guard !isBusy else { return }
        phase = .locating
        do {
            let coordinate = try await locationManager.requestLocation()
            try Task.checkCancellation()
            phase = .loading
            let weather = try await WeatherService().currentWeather(at: coordinate, apiKey: key)
            phase = .weather(weather, isExample: false)
        } catch is CancellationError {
            phase = .welcome
        } catch let error as LocationManager.Failure {
            phase = .failed(.location(error))
        } catch let error as WeatherService.Failure {
            phase = .failed(.weather(error))
        } catch {
            phase = .failed(.connection)
        }
    }
}

extension Color {
    static let armWeatherSky = Color(red: 0.08, green: 0.11, blue: 0.25)
}

struct AraratSky: View {
    let imageHeight: CGFloat

    var body: some View {
        Color.armWeatherSky
            .overlay(alignment: .bottom) {
                GeometryReader { geometry in
                    Image("AraratLandscape")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                }
                .frame(height: imageHeight)
                .mask {
                    LinearGradient(
                        stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.36)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
            .accessibilityHidden(true)
    }
}

struct WeatherActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 14)
            .foregroundStyle(Color.armWeatherSky)
            .background(.white.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 16))
    }
}

#Preview("Welcome") {
    ContentView()
}
