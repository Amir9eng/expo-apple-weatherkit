export type Coordinates = {
  /** -90 to 90 */
  latitude: number;
  /** -180 to 180 */
  longitude: number;
};

/** Units: °C, km/h, degrees. `date` is milliseconds since epoch (use `new Date(date)`). */
export type CurrentWeather = {
  date: number;
  temperature: number;
  /** "Feels like" temperature, °C. */
  apparentTemperature: number;
  /** Machine-readable condition, e.g. `"partlyCloudy"`. */
  condition: string;
  /** Human-readable condition, e.g. `"Partly Cloudy"`. */
  conditionDescription: string;
  /** SF Symbol name for the condition, e.g. `"cloud.sun"`. */
  symbolName: string;
  /** Relative humidity, 0 to 1. */
  humidity: number;
  /** km/h */
  windSpeed: number;
  /** Degrees, 0 = north. */
  windDirection: number;
  uvIndex: number;
  isDaylight: boolean;
};

/** One hour of the hourly forecast. Same units as `CurrentWeather`. */
export type HourWeather = {
  date: number;
  temperature: number;
  condition: string;
  conditionDescription: string;
  symbolName: string;
  /** Chance of precipitation, 0 to 1. */
  precipitationChance: number;
  humidity: number;
  windSpeed: number;
  uvIndex: number;
  isDaylight: boolean;
};

/** One day of the daily forecast (up to 10 days). */
export type DayWeather = {
  date: number;
  /** °C */
  highTemperature: number;
  /** °C */
  lowTemperature: number;
  condition: string;
  conditionDescription: string;
  symbolName: string;
  /** Chance of precipitation, 0 to 1. */
  precipitationChance: number;
  uvIndex: number;
  /** Milliseconds since epoch, or `null` when the sun doesn't rise that day (polar regions). */
  sunrise: number | null;
  /** Milliseconds since epoch, or `null` when the sun doesn't set that day. */
  sunset: number | null;
};

export type HourlyForecastOptions = {
  /** How many hours to return, starting at the current hour. 1 to 240, default 24.
   * Apple's forecast ends ~10 days out, so values near 240 may return a few fewer. */
  hours?: number;
};

/**
 * Apple requires apps using WeatherKit to display the Apple Weather mark
 * and a link to the legal attribution page.
 */
export type WeatherAttribution = {
  serviceName: string;
  legalPageURL: string;
  combinedMarkLightURL: string;
  combinedMarkDarkURL: string;
};

/** Error codes the Promises can reject with (`error.code`). */
export type WeatherKitErrorCode = 'ERR_INVALID_COORDINATES' | 'ERR_WEATHER_SERVICE' | 'ERR_UNAVAILABLE';
