import NativeWeatherKit from './ExpoWeatherkitModule';
import {
  Coordinates,
  CurrentWeather,
  DayWeather,
  HourWeather,
  HourlyForecastOptions,
  WeatherAttribution,
} from './ExpoWeatherkit.types';

export * from './ExpoWeatherkit.types';

class WeatherKitUnavailableError extends Error {
  code = 'ERR_UNAVAILABLE' as const;
  constructor(method: string) {
    super(`expo-apple-weatherkit: ${method}() is only available on iOS.`);
  }
}

function native(method: string) {
  if (!NativeWeatherKit) throw new WeatherKitUnavailableError(method);
  return NativeWeatherKit;
}

/** `true` on iOS. `false` on Android and web, where WeatherKit doesn't exist. */
export function isAvailable(): boolean {
  return NativeWeatherKit?.isAvailable() ?? false;
}

/**
 * Current conditions for a location.
 * @throws `ERR_INVALID_COORDINATES`, `ERR_WEATHER_SERVICE`, `ERR_UNAVAILABLE`
 */
export async function getCurrentWeather({ latitude, longitude }: Coordinates): Promise<CurrentWeather> {
  return native('getCurrentWeather').getCurrentWeather(latitude, longitude);
}

/** The Apple Weather attribution you must display in your app. */
export async function getAttribution(): Promise<WeatherAttribution> {
  return native('getAttribution').getAttribution();
}

/**
 * Hourly forecast starting now.
 * @throws `ERR_INVALID_COORDINATES`, `ERR_WEATHER_SERVICE`, `ERR_UNAVAILABLE`
 */
export async function getHourlyForecast(
  { latitude, longitude }: Coordinates,
  { hours = 24 }: HourlyForecastOptions = {}
): Promise<HourWeather[]> {
  return native('getHourlyForecast').getHourlyForecast(latitude, longitude, hours);
}

/**
 * Daily forecast, up to 10 days.
 * @throws `ERR_INVALID_COORDINATES`, `ERR_WEATHER_SERVICE`, `ERR_UNAVAILABLE`
 */
export async function getDailyForecast({ latitude, longitude }: Coordinates): Promise<DayWeather[]> {
  return native('getDailyForecast').getDailyForecast(latitude, longitude);
}
