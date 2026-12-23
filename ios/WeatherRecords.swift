import ExpoModulesCore
import Foundation
import WeatherKit

// A record is a typed object that crosses to JS (and back).
// Modules API 2.0: `@Record` turns every stored `var` into a field. No `@Field`, no `= 0` defaults,
// no empty `init()`: the macro writes the memberwise init and the JS conversions for us.
// A property with no default is "required", which is right here: we always fill every field.
// Units are fixed for v0.1: °C, km/h, degrees, km. Dates are milliseconds, like JS `Date.getTime()`.

@Record
struct CurrentWeatherRecord {
  var date: Double
  var temperature: Double           // °C
  var apparentTemperature: Double   // "feels like", °C
  var condition: String             // machine-readable, e.g. "partlyCloudy"
  var conditionDescription: String  // human-readable, e.g. "Partly Cloudy"
  var symbolName: String            // SF Symbol name, e.g. "cloud.sun"
  var humidity: Double              // 0…1
  var windSpeed: Double             // km/h
  var windDirection: Double         // degrees, 0 = north
  var uvIndex: Int
  var isDaylight: Bool
}

// The conversion from Apple's type lives in an extension, so it sits next to the init the macro
// generates instead of replacing it. `_ weather` means no label at the call site:
// CurrentWeatherRecord(current)   (Dojo World 3: argument labels)
extension CurrentWeatherRecord {
  init(_ weather: CurrentWeather) {
    self.init(
      date: weather.date.timeIntervalSince1970 * 1000,
      temperature: weather.temperature.converted(to: .celsius).value,
      apparentTemperature: weather.apparentTemperature.converted(to: .celsius).value,
      condition: weather.condition.rawValue,
      conditionDescription: weather.condition.description,
      symbolName: weather.symbolName,
      humidity: weather.humidity,
      windSpeed: weather.wind.speed.converted(to: .kilometersPerHour).value,
      windDirection: weather.wind.direction.converted(to: .degrees).value,
      uvIndex: weather.uvIndex.value,
      isDaylight: weather.isDaylight
    )
  }
}

@Record
struct AttributionRecord {
  var serviceName: String
  var legalPageURL: String
  var combinedMarkLightURL: String
  var combinedMarkDarkURL: String
}

extension AttributionRecord {
  init(_ attribution: WeatherAttribution) {
    self.init(
      serviceName: attribution.serviceName,
      legalPageURL: attribution.legalPageURL.absoluteString,
      combinedMarkLightURL: attribution.combinedMarkLightURL.absoluteString,
      combinedMarkDarkURL: attribution.combinedMarkDarkURL.absoluteString
    )
  }
}

// One hour of the hourly forecast. Same units as CurrentWeatherRecord.
@Record
struct HourWeatherRecord {
  var date: Double
  var temperature: Double           // °C
  var condition: String
  var conditionDescription: String
  var symbolName: String
  var precipitationChance: Double   // 0…1
  var humidity: Double              // 0…1
  var windSpeed: Double             // km/h
  var uvIndex: Int
  var isDaylight: Bool
}

extension HourWeatherRecord {
  init(_ hour: HourWeather) {
    self.init(
      date: hour.date.timeIntervalSince1970 * 1000,
      temperature: hour.temperature.converted(to: .celsius).value,
      condition: hour.condition.rawValue,
      conditionDescription: hour.condition.description,
      symbolName: hour.symbolName,
      precipitationChance: hour.precipitationChance,
      humidity: hour.humidity,
      windSpeed: hour.wind.speed.converted(to: .kilometersPerHour).value,
      uvIndex: hour.uvIndex.value,
      isDaylight: hour.isDaylight
    )
  }
}

// One day of the 10-day forecast.
@Record
struct DayWeatherRecord {
  var date: Double
  var highTemperature: Double       // °C
  var lowTemperature: Double        // °C
  var condition: String
  var conditionDescription: String
  var symbolName: String
  var precipitationChance: Double   // 0…1
  var uvIndex: Int
  // Optional: near the poles the sun may not rise or set at all that day. nil becomes `null` in JS.
  var sunrise: Double?
  var sunset: Double?
}

extension DayWeatherRecord {
  init(_ day: DayWeather) {
    self.init(
      date: day.date.timeIntervalSince1970 * 1000,
      highTemperature: day.highTemperature.converted(to: .celsius).value,
      lowTemperature: day.lowTemperature.converted(to: .celsius).value,
      condition: day.condition.rawValue,
      conditionDescription: day.condition.description,
      symbolName: day.symbolName,
      precipitationChance: day.precipitationChance,
      uvIndex: day.uvIndex.value,
      // Optional chaining + map: only convert when there is a date (Dojo World 2: optionals).
      sunrise: day.sun.sunrise.map { $0.timeIntervalSince1970 * 1000 },
      sunset: day.sun.sunset.map { $0.timeIntervalSince1970 * 1000 }
    )
  }
}
