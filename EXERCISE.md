# 🧑‍💻 Your turn: hourly and daily forecasts

> **Status:** a solution is already in the code, so the example app works. To do the exercise yourself, delete:
> `HourWeatherRecord` and `DayWeatherRecord` in `ios/WeatherRecords.swift`, the two `AsyncFunction`s
> under "Exercise solution" in `ios/ExpoWeatherkitModule.swift`, and the forecast types/functions in `src/`.
> Then follow the steps below. `git diff` shows what you removed if you get stuck; `git checkout .` brings it back.

`getCurrentWeather` is done and works end to end. Now you add two functions **yourself**, copying its pattern.
This is your first real Swift. Every concept here is one you've already met in the Swift Dojo.

**Goal (JS side when you're done):**

```ts
const hours = await getHourlyForecast({ latitude: 12.0, longitude: 8.59 }, { hours: 12 });
const days = await getDailyForecast({ latitude: 12.0, longitude: 8.59 });
```

---

## Step 1: the Records (`ios/WeatherRecords.swift`)

Add two structs next to `CurrentWeatherRecord`.

**`HourWeatherRecord`**: built from Apple's `HourWeather`:

| Field                                       | Swift type | Source                                            |
| ------------------------------------------- | ---------- | ------------------------------------------------- |
| date                                        | Double     | `hour.date` → ms (copy from CurrentWeatherRecord) |
| temperature                                 | Double     | `hour.temperature`, in °C                         |
| condition, conditionDescription, symbolName | String     | same as current                                   |
| precipitationChance                         | Double     | `hour.precipitationChance` (0…1)                  |
| humidity                                    | Double     | `hour.humidity`                                   |
| windSpeed                                   | Double     | `hour.wind.speed`, in km/h                        |
| uvIndex                                     | Int        | `hour.uvIndex.value`                              |
| isDaylight                                  | Bool       | `hour.isDaylight`                                 |

**`DayWeatherRecord`**: built from Apple's `DayWeather`:

| Field                                       | Swift type  | Source                                                     |
| ------------------------------------------- | ----------- | ---------------------------------------------------------- |
| date                                        | Double      | `day.date` → ms                                            |
| highTemperature, lowTemperature             | Double      | `day.highTemperature`, `day.lowTemperature` in °C          |
| condition, conditionDescription, symbolName | String      | same as current                                            |
| precipitationChance                         | Double      | `day.precipitationChance`                                  |
| uvIndex                                     | Int         | `day.uvIndex.value`                                        |
| sunrise, sunset                             | **Double?** | `day.sun.sunrise`, `day.sun.sunset`: these are **`Date?`** |

⚠️ **The trap (Dojo World 2):** at the North Pole in winter there is no sunrise, so `day.sun.sunrise` is optional.
Declare the field as `@Field var sunrise: Double? = nil` and convert with optional chaining (`?.`).
JS will receive `null` when there's no sunrise.

## Step 2: the functions (`ios/ExpoWeatherkitModule.swift`)

Where it says `// 🧑‍💻 YOUR TURN`, add:

- **`getHourlyForecast`**: `(latitude: Double, longitude: Double, hours: Int)` → `[HourWeatherRecord]`
  - Ask WeatherKit with `including: .hourly`. You get a `Forecast<HourWeather>`; the array is `.forecast`.
  - Keep only the first `hours` items, then convert each one.
- **`getDailyForecast`**: `(latitude: Double, longitude: Double)` → `[DayWeatherRecord]`
  - Same idea with `including: .daily`.

Reuse `makeLocation(...)` and `fetch { ... }`. Don't call WeatherKit without `fetch`, or errors won't get our nice codes.

## Step 3: TypeScript (`src/`)

1. `ExpoWeatherkit.types.ts`: add `HourWeather` and `DayWeather` types. Remember `sunrise: number | null`.
2. `ExpoWeatherkitModule.ts`: add both methods to the `declare class`.
3. `index.ts`: add `getHourlyForecast(coords, { hours = 24 } = {})` and `getDailyForecast(coords)`, following `getCurrentWeather`.

## Step 4: show it in `example/App.tsx`

Under the current-weather card, list the next 12 hours (time + °C) and the next 7 days (high/low).

## Step 5: build and check

```bash
cd expo-weatherkit
npm run prepare                 # TypeScript must compile with no errors
cd example && npx expo run:ios  # builds the Swift and opens the Simulator
```

Swift errors show up in the terminal output as `ExpoWeatherkitModule.swift:LINE:COL: error: …`, just like in the Dojo.

---

## Hints (only open one when you're stuck for more than 15 minutes)

<details><summary>Hint 1: how to keep only the first N items</summary>

Arrays have `.prefix(n)`, which gives the first `n` elements (like `.slice(0, n)` in JS).
Then `.map { ... }`, just like Dojo World 4.
</details>

<details><summary>Hint 2: converting an optional Date</summary>

`day.sun.sunrise?.timeIntervalSince1970` is a `Double?`: nil stays nil.
Multiply inside a `map`: `day.sun.sunrise.map { $0.timeIntervalSince1970 * 1000 }`.
</details>

<details><summary>Hint 3: the shape of getHourlyForecast</summary>

```swift
AsyncFunction("getHourlyForecast") { (latitude: Double, longitude: Double, hours: Int) async throws -> [HourWeatherRecord] in
  let location = try makeLocation(latitude: latitude, longitude: longitude)
  let forecast = try await fetch { /* ask WeatherKit for .hourly */ }
  return /* first `hours` items of forecast.forecast, each turned into a HourWeatherRecord */
}
```

</details>

When it builds and the Simulator shows the hours and days, tell Claude. We'll review your Swift together like a real PR.
