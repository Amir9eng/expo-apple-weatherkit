// Expo config plugin: adds the WeatherKit entitlement to the app during `expo prebuild`.
// Usage in app.json:  "plugins": ["expo-apple-weatherkit"]
const { createRunOncePlugin, withEntitlementsPlist } = require('expo/config-plugins');

const pkg = require('./package.json');

const withWeatherKit = (config) =>
  withEntitlementsPlist(config, (cfg) => {
    cfg.modResults['com.apple.developer.weatherkit'] = true;
    return cfg;
  });

module.exports = createRunOncePlugin(withWeatherKit, pkg.name, pkg.version);
