# expo-apple-weatherkit

Apple **WeatherKit** for Expo and React Native: current conditions, hourly forecast and 10-day forecast, from Apple Weather. Written in Swift on the Expo Modules API, fully typed.

<p align="center">
  <img src="https://raw.githubusercontent.com/Amir9eng/expo-apple-weatherkit/main/docs/current.png" alt="Current weather in Kano: 28°C, humidity, wind and UV index" width="360">
  <img src="https://raw.githubusercontent.com/Amir9eng/expo-apple-weatherkit/main/docs/forecast.png" alt="7-day forecast with conditions, lows and highs" width="360">
  <br>
  <sub>Screenshots from the example app. Weather data from <a href="https://weatherkit.apple.com/legal-attribution.html">Apple Weather</a>.</sub>
</p>

```ts
import { getCurrentWeather } from 'expo-apple-weatherkit';

const weather = await getCurrentWeather({ latitude: 12.0022, longitude: 8.592 });
console.log(`${Math.round(weather.temperature)}°C, ${weather.conditionDescription}`);
// 26°C, Mostly Cloudy
```

- No API key or backend: WeatherKit's native Swift API signs requests with your app's identity.
- 500,000 calls a month are included with an Apple Developer Program membership.
- Units are fixed and predictable: °C, km/h, degrees, and dates in milliseconds (ready for `new Date(ms)`).
- Errors come with stable `code`s you can switch on.

| Platform | Supported |
|---|---|
| iOS 16.4+ | ✅ |
| Android, web | ❌ `isAvailable()` returns `false`, other calls reject with `ERR_UNAVAILABLE` |

Needs **Expo SDK 59 or later** (the module uses Expo's Modules API 2.0). On SDK 58, install version 0.1.x: `npx expo install expo-apple-weatherkit@0.1`.

Needs a [development build](https://docs.expo.dev/develop/development-builds/introduction/). It does not work in Expo Go, because Expo Go doesn't include this native code or the WeatherKit entitlement.

## Installation

```bash
npx expo install expo-apple-weatherkit
```

### 1. Add the config plugin

In `app.json` (or `app.config.js`):

```json
{
  "expo": {
    "ios": {
      "bundleIdentifier": "com.yourcompany.yourapp"
    },
    "plugins": ["expo-apple-weatherkit"]
  }
}
```

The plugin adds the `com.apple.developer.weatherkit` entitlement to your iOS app during `npx expo prebuild`. It takes no options.

**Bare React Native** (no prebuild): install [`expo`](https://docs.expo.dev/bare/installing-expo-modules/) first, then in Xcode open your target → **Signing & Capabilities** → **+ Capability** → **WeatherKit**.

### 2. Enable WeatherKit for your App ID (Apple Developer portal)

WeatherKit only answers apps whose App ID has it enabled. Do this once per bundle identifier:

1. Go to [Certificates, Identifiers & Profiles → Identifiers](https://developer.apple.com/account/resources/identifiers/list).
2. Open your App ID, or click **+** to register one with the same bundle identifier as in `app.json`.
3. On the **Capabilities** tab, tick **WeatherKit**.
4. On the **App Services** tab, tick **WeatherKit** too. **Both are needed.**
5. Click **Save** (or **Continue → Register** for a new App ID).

It can take up to **30 minutes** after enabling before requests succeed. Until then you'll get `ERR_WEATHER_SERVICE`.

### 3. Rebuild

```bash
npx expo prebuild --clean   # if you use prebuild
npx expo run:ios
```

Your build must be signed with your team (set `ios.appleTeamId` in `app.json`, or pick the team in Xcode), because WeatherKit identifies your app through its signature.

## Usage

```tsx
import * as WeatherKit from 'expo-apple-weatherkit';

const kano = { latitude: 12.0022, longitude: 8.592 };

const [current, hours, days] = await Promise.all([
  WeatherKit.getCurrentWeather(kano),
  WeatherKit.getHourlyForecast(kano, { hours: 12 }),
  WeatherKit.getDailyForecast(kano),
]);

hours.forEach((h) => console.log(new Date(h.date).getHours(), Math.round(h.temperature)));
```

### Apple Weather attribution (required)

Apple's terms require apps that show WeatherKit data to display the Apple Weather mark and a link to the legal attribution page. `getAttribution()` gives you both:

```tsx
import { Image, Linking, Pressable, useColorScheme } from 'react-native';
import { getAttribution, type WeatherAttribution } from 'expo-apple-weatherkit';

function AppleWeatherAttribution({ attribution }: { attribution: WeatherAttribution }) {
  const dark = useColorScheme() === 'dark';
  return (
    <Pressable onPress={() => Linking.openURL(attribution.legalPageURL)}>
      <Image
        source={{ uri: dark ? attribution.combinedMarkDarkURL : attribution.combinedMarkLightURL }}
        style={{ width: 120, height: 20 }}
        resizeMode="contain"
      />
    </Pressable>
  );
}
```

See [Apple's WeatherKit attribution guidelines](https://developer.apple.com/weatherkit/get-started/).

## API

All coordinate-based functions take `{ latitude, longitude }`: latitude -90 to 90, longitude -180 to 180.

### `isAvailable(): boolean`

`true` on iOS. `false` on Android and web. Synchronous.

### `getCurrentWeather(coords): Promise<CurrentWeather>`

| Field | Type | Notes |
|---|---|---|
| `date` | `number` | When the conditions were measured, ms since epoch |
| `temperature` | `number` | °C |
| `apparentTemperature` | `number` | "Feels like", °C |
| `condition` | `string` | Machine-readable, e.g. `"mostlyCloudy"` |
| `conditionDescription` | `string` | Human-readable, e.g. `"Mostly Cloudy"` |
| `symbolName` | `string` | SF Symbol name, e.g. `"cloud.sun"` |
| `humidity` | `number` | 0 to 1 |
| `windSpeed` | `number` | km/h |
| `windDirection` | `number` | Degrees, 0 = north |
| `uvIndex` | `number` | |
| `isDaylight` | `boolean` | |

### `getHourlyForecast(coords, options?): Promise<HourWeather[]>`

Hours starting from the current hour. `options.hours` is how many to return: 1 to 240, default `24`.
Apple's forecast ends about 10 days from now, so asking for close to 240 can return a few fewer (e.g. 235).

| Field | Type | Notes |
|---|---|---|
| `date` | `number` | Start of the hour, ms since epoch |
| `temperature` | `number` | °C |
| `condition`, `conditionDescription`, `symbolName` | `string` | As above |
| `precipitationChance` | `number` | 0 to 1 |
| `humidity` | `number` | 0 to 1 |
| `windSpeed` | `number` | km/h |
| `uvIndex` | `number` | |
| `isDaylight` | `boolean` | |

### `getDailyForecast(coords): Promise<DayWeather[]>`

Up to 10 days, starting today.

| Field | Type | Notes |
|---|---|---|
| `date` | `number` | Start of the day, ms since epoch |
| `highTemperature` | `number` | °C |
| `lowTemperature` | `number` | °C |
| `condition`, `conditionDescription`, `symbolName` | `string` | As above |
| `precipitationChance` | `number` | 0 to 1 |
| `uvIndex` | `number` | |
| `sunrise` | `number \| null` | ms since epoch. `null` when the sun doesn't rise that day (polar regions) |
| `sunset` | `number \| null` | ms since epoch. `null` when the sun doesn't set that day |

Dates are absolute timestamps. Format them in the location's time zone if it differs from the device's.

### `getAttribution(): Promise<WeatherAttribution>`

| Field | Type |
|---|---|
| `serviceName` | `string` (`"Apple Weather"`) |
| `legalPageURL` | `string` |
| `combinedMarkLightURL` | `string` (mark for light backgrounds) |
| `combinedMarkDarkURL` | `string` (mark for dark backgrounds) |

### Errors

Promises reject with an `Error` that has a `code`:

| `code` | When |
|---|---|
| `ERR_INVALID_COORDINATES` | Latitude or longitude out of range |
| `ERR_WEATHER_SERVICE` | WeatherKit failed: no network, WeatherKit not enabled for the App ID (or not yet active), missing entitlement, or quota exceeded. `message` has Apple's reason |
| `ERR_UNAVAILABLE` | Called on Android or web |

```ts
import type { WeatherKitErrorCode } from 'expo-apple-weatherkit';

try {
  await getCurrentWeather(coords);
} catch (e: any) {
  if ((e.code as WeatherKitErrorCode) === 'ERR_WEATHER_SERVICE') showOfflineState();
}
```

## Example app

[`example/`](https://github.com/Amir9eng/expo-apple-weatherkit/tree/main/example) is a full Expo app showing current weather, the next 12 hours, 7 days, error handling and the attribution link.

```bash
git clone https://github.com/Amir9eng/expo-apple-weatherkit
cd expo-apple-weatherkit && npm install && npm run prepare
cd example && npm install
```

Set your own `ios.bundleIdentifier` and `ios.appleTeamId` in `example/app.json`, enable WeatherKit for that App ID (step 2 above), then run `npx expo run:ios`.

## Troubleshooting

- **`ERR_WEATHER_SERVICE` with an authorization error:** WeatherKit isn't enabled on *both* the Capabilities and App Services tabs, the change is less than ~30 minutes old, or the build isn't signed with your team.
- **"Cannot find native module 'ExpoWeatherkit'" / `isAvailable()` is `false` on iOS:** you're in Expo Go, or you haven't rebuilt since installing. Run `npx expo run:ios`.
- **Works in the Simulator but not on a device (or the reverse):** check that both builds use the same bundle identifier and team.

## Roadmap

- Minute-by-minute precipitation (`.minute`)
- Severe weather alerts (`.alerts`)
- Unit options (°F, mph)
- Historical weather (`.daily(startDate:endDate:)`)

## License

MIT
