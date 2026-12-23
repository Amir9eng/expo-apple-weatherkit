import CoreLocation
import ExpoModulesCore
import WeatherKit

// The module's API: everything JavaScript can call. (Dojo World 11: "The Bridge".)
//
// Modules API 2.0: no `definition()` block. Each JS function is a normal Swift method marked `@JS`,
// and `@ExpoModule` writes the code that binds them. The argument is the name JS uses in
// requireNativeModule('ExpoWeatherkit'); without it, it would be the class name.
@ExpoModule("ExpoWeatherkit")
public final class ExpoWeatherkitModule {
  // A synchronous method = `Function`: JS gets the value immediately, no Promise.
  // WeatherKit exists on every iOS version this module supports (16.4+, see the podspec).
  @JS
  func isAvailable() -> Bool {
    true
  }

  // An `async` method = `AsyncFunction`: JS gets a Promise.
  //   `await` = wait for Apple's servers; a `throw` = a rejected Promise in JS.
  @JS
  func getCurrentWeather(latitude: Double, longitude: Double) async throws -> CurrentWeatherRecord {
    let location = try makeLocation(latitude: latitude, longitude: longitude)
    let current = try await fetch {
      try await WeatherService.shared.weather(for: location, including: .current)
    }
    return CurrentWeatherRecord(current)
  }

  // Apple requires apps to show "Weather" attribution with a link to its legal page.
  @JS
  func getAttribution() async throws -> AttributionRecord {
    let attribution = try await fetch {
      try await WeatherService.shared.attribution
    }
    return AttributionRecord(attribution)
  }

  // Exercise solution (see EXERCISE.md to try it yourself).
  @JS
  func getHourlyForecast(latitude: Double, longitude: Double, hours: Int) async throws -> [HourWeatherRecord] {
    let location = try makeLocation(latitude: latitude, longitude: longitude)
    // Plain `.hourly` only returns ~25 hours, so ask for an explicit range (WeatherKit allows up to 10 days).
    let count = min(max(hours, 1), 240)
    let now = Date()
    let start = Calendar.current.dateInterval(of: .hour, for: now)?.start ?? now  // the current hour, like `.hourly`
    let end = start.addingTimeInterval(Double(count) * 3600)
    let hourly = try await fetch {
      try await WeatherService.shared.weather(for: location, including: .hourly(startDate: start, endDate: end))
    }
    return hourly.forecast.prefix(count).map { HourWeatherRecord($0) }
  }

  @JS
  func getDailyForecast(latitude: Double, longitude: Double) async throws -> [DayWeatherRecord] {
    let location = try makeLocation(latitude: latitude, longitude: longitude)
    let daily = try await fetch { try await WeatherService.shared.weather(for: location, including: .daily) }
    return daily.forecast.map { DayWeatherRecord($0) }
  }
}

// MARK: - Helpers (plain functions, so every @JS method can reuse them)

/// Validates coordinates before we call Apple. (Dojo World 8: `guard … else { throw }`.)
func makeLocation(latitude: Double, longitude: Double) throws -> CLLocation {
  guard (-90...90).contains(latitude), (-180...180).contains(longitude) else {
    throw InvalidCoordinatesException((latitude: latitude, longitude: longitude))
  }
  return CLLocation(latitude: latitude, longitude: longitude)
}

/// Runs a WeatherKit request and turns any Apple error into our own clear exception.
/// `<T>` is a generic (Dojo World 7): it works for CurrentWeather, forecasts, attribution, anything.
/// `operation` is a closure (Dojo World 4) that we call with `await`.
func fetch<T>(_ operation: () async throws -> T) async throws -> T {
  do {
    return try await operation()
  } catch let error as Exception {
    throw error  // already one of ours: pass it through untouched
  } catch {
    throw WeatherServiceException(error.localizedDescription)
  }
}
