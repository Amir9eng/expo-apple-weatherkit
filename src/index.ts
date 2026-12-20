// Reexport the native module. On web, it will be resolved to ExpoWeatherkitModule.web.ts
// and on native platforms to ExpoWeatherkitModule.ts
export { default } from './ExpoWeatherkitModule';
export * from './ExpoWeatherkit.types';
