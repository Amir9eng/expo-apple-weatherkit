import { NativeModule, requireOptionalNativeModule } from 'expo';

import { CurrentWeather, DayWeather, HourWeather, WeatherAttribution } from './ExpoWeatherkit.types';

// Mirrors the Swift `definition()`: one line per Function / AsyncFunction.
export declare class ExpoWeatherkitNativeModule extends NativeModule<{}> {
  isAvailable(): boolean;
  getCurrentWeather(latitude: number, longitude: number): Promise<CurrentWeather>;
  getAttribution(): Promise<WeatherAttribution>;
  getHourlyForecast(latitude: number, longitude: number, hours: number): Promise<HourWeather[]>;
  getDailyForecast(latitude: number, longitude: number): Promise<DayWeather[]>;
}

// "Optional" so importing the package on Android doesn't crash: it's just `null` there.
export default requireOptionalNativeModule<ExpoWeatherkitNativeModule>('ExpoWeatherkit');
