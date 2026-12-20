import ExpoModulesCore
import Foundation
import WeatherKit

// A `Record` is Expo's way to send a typed object to JS (and receive one).
// Each `@Field` becomes a property on the JS object. The `= 0` defaults are required by Record.
// Units are fixed for v0.1: °C, km/h, degrees, km. Dates are milliseconds, like JS `Date.getTime()`.

struct CurrentWeatherRecord: Record {
  @Field var date: Double = 0
  @Field var temperature: Double = 0           // °C
  @Field var apparentTemperature: Double = 0   // "feels like", °C
  @Field var condition: String = ""            // machine-readable, e.g. "partlyCloudy"
  @Field var conditionDescription: String = "" // human-readable, e.g. "Partly Cloudy"
  @Field var symbolName: String = ""           // SF Symbol name, e.g. "cloud.sun"
  @Field var humidity: Double = 0              // 0…1
  @Field var windSpeed: Double = 0             // km/h
  @Field var windDirection: Double = 0         // degrees, 0 = north
  @Field var uvIndex: Int = 0
  @Field var isDaylight: Bool = false

  // Record needs an empty initializer...
  init() {}

  // ...and this one converts Apple's type into ours. `_ weather` means no label at the call site:
  // CurrentWeatherRecord(current)   (Dojo World 3: argument labels)
  init(_ weather: CurrentWeather) {
    date = weather.date.timeIntervalSince1970 * 1000
    temperature = weather.temperature.converted(to: .celsius).value
    apparentTemperature = weather.apparentTemperature.converted(to: .celsius).value
    condition = weather.condition.rawValue
    conditionDescription = weather.condition.description
    symbolName = weather.symbolName
    humidity = weather.humidity
    windSpeed = weather.wind.speed.converted(to: .kilometersPerHour).value
    windDirection = weather.wind.direction.converted(to: .degrees).value
    uvIndex = weather.uvIndex.value
    isDaylight = weather.isDaylight
  }
}

struct AttributionRecord: Record {
  @Field var serviceName: String = ""
  @Field var legalPageURL: String = ""
  @Field var combinedMarkLightURL: String = ""
  @Field var combinedMarkDarkURL: String = ""

  init() {}

  init(_ attribution: WeatherAttribution) {
    serviceName = attribution.serviceName
    legalPageURL = attribution.legalPageURL.absoluteString
    combinedMarkLightURL = attribution.combinedMarkLightURL.absoluteString
    combinedMarkDarkURL = attribution.combinedMarkDarkURL.absoluteString
  }
}

// One hour of the hourly forecast. Same units as CurrentWeatherRecord.
struct HourWeatherRecord: Record {
  @Field var date: Double = 0
  @Field var temperature: Double = 0           // °C
  @Field var condition: String = ""
  @Field var conditionDescription: String = ""
  @Field var symbolName: String = ""
  @Field var precipitationChance: Double = 0   // 0…1
  @Field var humidity: Double = 0              // 0…1
  @Field var windSpeed: Double = 0             // km/h
  @Field var uvIndex: Int = 0
  @Field var isDaylight: Bool = false

  init() {}

  init(_ hour: HourWeather) {
    date = hour.date.timeIntervalSince1970 * 1000
    temperature = hour.temperature.converted(to: .celsius).value
    condition = hour.condition.rawValue
    conditionDescription = hour.condition.description
    symbolName = hour.symbolName
    precipitationChance = hour.precipitationChance
    humidity = hour.humidity
    windSpeed = hour.wind.speed.converted(to: .kilometersPerHour).value
    uvIndex = hour.uvIndex.value
    isDaylight = hour.isDaylight
  }
}

// One day of the 10-day forecast.
struct DayWeatherRecord: Record {
  @Field var date: Double = 0
  @Field var highTemperature: Double = 0       // °C
  @Field var lowTemperature: Double = 0        // °C
  @Field var condition: String = ""
  @Field var conditionDescription: String = ""
  @Field var symbolName: String = ""
  @Field var precipitationChance: Double = 0   // 0…1
  @Field var uvIndex: Int = 0
  // Optional: near the poles the sun may not rise or set at all that day. nil becomes `null` in JS.
  @Field var sunrise: Double? = nil
  @Field var sunset: Double? = nil

  init() {}

  init(_ day: DayWeather) {
    date = day.date.timeIntervalSince1970 * 1000
    highTemperature = day.highTemperature.converted(to: .celsius).value
    lowTemperature = day.lowTemperature.converted(to: .celsius).value
    condition = day.condition.rawValue
    conditionDescription = day.condition.description
    symbolName = day.symbolName
    precipitationChance = day.precipitationChance
    uvIndex = day.uvIndex.value
    // Optional chaining + map: only convert when there is a date (Dojo World 2: optionals).
    sunrise = day.sun.sunrise.map { $0.timeIntervalSince1970 * 1000 }
    sunset = day.sun.sunset.map { $0.timeIntervalSince1970 * 1000 }
  }
}
