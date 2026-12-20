import ExpoModulesCore

// Expo turns these into rejected Promises. The JS `error.code` comes from the class name:
//   InvalidCoordinatesException → "ERR_INVALID_COORDINATES"
// `GenericException<T>` carries a value (`param`) we can use in the message. (Dojo World 7: generics.)
// `@unchecked Sendable` repeats the parent class's promise that it's safe to share across threads (Dojo World 9).

final class InvalidCoordinatesException: GenericException<(latitude: Double, longitude: Double)>, @unchecked Sendable {
  override var reason: String {
    "Invalid coordinates (\(param.latitude), \(param.longitude)). Latitude must be between -90 and 90, longitude between -180 and 180."
  }
}

final class WeatherServiceException: GenericException<String>, @unchecked Sendable {
  override var reason: String {
    "WeatherKit request failed: \(param). If this is an authorization error, check that WeatherKit is enabled for your App ID (Capabilities AND App Services) and that the app has the com.apple.developer.weatherkit entitlement (add the 'expo-apple-weatherkit' config plugin)."
  }
}
