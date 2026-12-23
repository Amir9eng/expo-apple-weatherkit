# Changelog

## Unreleased (0.2.0)

- Needs Expo SDK 59 or later. On SDK 58, stay on 0.1.x.
- Native code moved to Expo Modules API 2.0: `@ExpoModule`, `@JS` and `@Record` instead of `definition()` and `@Field`.
  The JS API is the same. See [MODULES_API_2.md](MODULES_API_2.md) for what changed and what to watch out for.

## 0.1.1

- README: add screenshots of current weather and the forecast. No code changes.

## 0.1.0

First release.

- `getCurrentWeather`, `getHourlyForecast`, `getDailyForecast`, `getAttribution`, `isAvailable`.
- Config plugin that adds the WeatherKit entitlement.
- Error codes: `ERR_INVALID_COORDINATES`, `ERR_WEATHER_SERVICE`, `ERR_UNAVAILABLE`.
