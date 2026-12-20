import type { ExpoWeatherkitNativeModule } from './ExpoWeatherkitModule';

// WeatherKit is Apple-only. On web, the module is simply not there.
const module: ExpoWeatherkitNativeModule | null = null;
export default module;
