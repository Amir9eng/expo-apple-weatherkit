import CoreLocation
import ExpoModulesCore
import WeatherKit
 
// The module's API: everything JavaScript can call. (Dojo World 11: "The Bridge".)
public class ExpoWeatherkitModule: Module {
  public func definition() -> ModuleDefinition {
    // The name JS uses in requireNativeModule('ExpoWeatherkit').
    Name("ExpoWeatherkit")

    // `Function` = synchronous: JS gets the value immediately, no Promise.
    // WeatherKit exists on every iOS version this module supports (16.4+, see the podspec).
    Function("isAvailable") { () -> Bool in
      return true
    }

    // `AsyncFunction` = JS gets a Promise. The closure is `async throws`:
    //   `await` = wait for Apple's servers; a `throw` = a rejected Promise in JS.
    AsyncFunction("getCurrentWeather") { (latitude: Double, longitude: Double) async throws -> CurrentWeatherRecord in
      let location = try makeLocation(latitude: latitude, longitude: longitude)
      let current = try await fetch {
        try await WeatherService.shared.weather(for: location, including: .current)
      }
      return CurrentWeatherRecord(current)
    } 
 
    // Apple requires apps to show "Weather" attribution with a link to its legal page.
    AsyncFunction("getAttribution") { () async throws -> AttributionRecord in
      let attribution = try await fetch {
        try await WeatherService.shared.attribution
      }
      return AttributionRecord(attribution)
    }

    // Exercise solution (see EXERCISE.md to try it yourself).
    AsyncFunction("getHourlyForecast") { (latitude: Double, longitude: Double, hours: Int) async throws -> [HourWeatherRecord] in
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

    AsyncFunction("getDailyForecast") { (latitude: Double, longitude: Double) async throws -> [DayWeatherRecord] in
      let location = try makeLocation(latitude: latitude, longitude: longitude)
      let daily = try await fetch { try await WeatherService.shared.weather(for: location, including: .daily) }
      return daily.forecast.map { DayWeatherRecord($0) }
    }
  }
}

// MARK: - Helpers (plain functions, so every AsyncFunction can reuse them)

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
