import { NativeModule, requireNativeModule } from 'expo';

declare class ExpoWeatherkitModule extends NativeModule<{}> {
  hello(): string;
  setValueAsync(value: string): Promise<void>;
}

export default requireNativeModule<ExpoWeatherkitModule>('ExpoWeatherkit');
