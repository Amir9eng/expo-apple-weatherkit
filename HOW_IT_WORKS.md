# How expo-apple-weatherkit works

Read this whenever you want to understand what a file does or why the code looks the way it does.
It follows one call from your JavaScript all the way to Apple's servers and back.

---

## 1. The big picture

```
example/App.tsx                  your app calls getCurrentWeather({ latitude, longitude })
      │
src/index.ts                     the JS function people import: checks we're on iOS, calls native
      │
src/ExpoWeatherkitModule.ts      tells TypeScript what the native module looks like
      │  ── the bridge (Expo Modules / JSI) ──
ios/ExpoWeatherkitModule.swift   the Swift functions JS can call
      │
ios/WeatherRecords.swift         turns Apple's weather types into plain JS objects
ios/WeatherExceptions.swift      turns failures into JS errors with a `code`
      │
Apple WeatherKit                 WeatherService.shared → Apple's servers
```

Everything else supports this chain:

| File | What it's for |
|---|---|
| `app.plugin.js` | Config plugin. Adds the WeatherKit entitlement to any app that installs the package |
| `ios/ExpoWeatherkit.podspec` | Tells CocoaPods how to build the Swift files, and links `WeatherKit` and `CoreLocation` |
| `expo-module.config.json` | Tells Expo's autolinking which Swift class is the module (`ExpoWeatherkitModule`) |
| `src/ExpoWeatherkitModule.web.ts` | On web there is no WeatherKit, so the module is `null` |
| `src/ExpoWeatherkit.types.ts` | The TypeScript types users see. Must match the Swift Records field by field |
| `example/` | A real Expo app for testing. Its `tsconfig.json` points `expo-apple-weatherkit` at `../src`, so JS edits show instantly |
| `.nvmrc` | Node 22. Your default Node 24.1 is too old for Expo 58 |
| `EXERCISE.md` | The hourly/daily exercise, to redo later |

---

## 2. Following one call: `getCurrentWeather`

### Step 1: JavaScript (`src/index.ts`)

```ts
export async function getCurrentWeather({ latitude, longitude }: Coordinates): Promise<CurrentWeather> {
  return native('getCurrentWeather').getCurrentWeather(latitude, longitude);
}
```

- The public function takes one object (nice for JS users) but the native function takes two numbers.
  Swift functions bridged by Expo take positional arguments, so the JS wrapper spreads them out.
- `async` makes sure every failure becomes a **rejected Promise**, even the Android check below. Without it,
  `native(...)` would throw immediately and `getCurrentWeather(c).catch(...)` wouldn't catch it.
- `native(...)` throws `ERR_UNAVAILABLE` on Android/web, where the native module is `null`.
  That's why `ExpoWeatherkitModule.ts` uses `requireOptionalNativeModule` and not `requireNativeModule`:
  the optional version returns `null` instead of crashing on import.

### Step 2: Swift entry point (`ios/ExpoWeatherkitModule.swift`)

This module uses Expo's **Modules API 2.0** (SDK 59 and later): plain Swift methods, marked with macros.

```swift
@ExpoModule("ExpoWeatherkit")
public final class ExpoWeatherkitModule {
  @JS
  func getCurrentWeather(latitude: Double, longitude: Double) async throws -> CurrentWeatherRecord {
    let location = try makeLocation(latitude: latitude, longitude: longitude)
    let current = try await fetch { try await WeatherService.shared.weather(for: location, including: .current) }
    return CurrentWeatherRecord(current)
  }
}
```

Read it like this:

- `@ExpoModule` and `@JS` are **macros**: code that writes code while Swift compiles. Like a Babel plugin in JS,
  they read your class and generate the boring part, the code that connects each method to JavaScript.
  You can see what they wrote in Xcode: right-click `@JS` › Expand Macro.
- `@ExpoModule("ExpoWeatherkit")` sets the name JS uses in `requireOptionalNativeModule('ExpoWeatherkit')`.
  They must match. **Don't drop the argument:** without it the name is the class name (`ExpoWeatherkitModule`),
  it still builds, and JS just doesn't find the module (`isAvailable()` turns `false`). No error, no warning.
- `@JS` on a method means "JavaScript can call this". The method's name is the JS name.
  - The parameters `(latitude: Double, longitude: Double)` are the JS arguments, in order.
    Expo converts the JS numbers for you and rejects wrong types. The labels don't matter to JS.
  - `async` means JS gets a **Promise**, and the method can `await`. `throws` means it can fail:
    a thrown error becomes a **rejected Promise**.
  - `-> CurrentWeatherRecord` is what resolves the Promise.
- A method without `async`, like `isAvailable()`, is **synchronous**: JS gets the value directly, no Promise.

Before SDK 59 (version 0.1.x of this module) the same thing was written inside a `definition()` block:

```swift
public class ExpoWeatherkitModule: Module {
  public func definition() -> ModuleDefinition {
    Name("ExpoWeatherkit")
    AsyncFunction("getCurrentWeather") { (latitude: Double, longitude: Double) async throws -> CurrentWeatherRecord in
      ...
    }
  }
}
```

`definition()` is a **result builder** (the SwiftUI `VStack { ... }` feature): one call per JS function,
each with a closure. It works, but big closures in it can make Swift's type checker give up
("failed to produce diagnostic"). With `@JS`, each function is an ordinary method, so errors point at the right line.

Swift ↔ JS cheat sheet:

| Swift | JS |
|---|---|
| `try await something()` | `await something()` inside a `try` |
| `throw SomeException(...)` | `reject(new Error(...))` |
| `async throws -> T` | `Promise<T>` |
| `Double`, `Int` | `number` |
| `String`, `Bool` | `string`, `boolean` |
| `[T]` (array) | `T[]` |
| `T?` (optional) | `T \| null` |
| a `Record` | a plain object |

### Step 3: Validation with `guard` (`makeLocation`)

```swift
func makeLocation(latitude: Double, longitude: Double) throws -> CLLocation {
  guard (-90...90).contains(latitude), (-180...180).contains(longitude) else {
    throw InvalidCoordinatesException((latitude: latitude, longitude: longitude))
  }
  return CLLocation(latitude: latitude, longitude: longitude)
}
```

- `guard condition else { exit }` is an **early return**: "this must be true, otherwise leave now".
  The `else` block must leave the function (`return` or `throw`). It's the Swift version of
  `if (!valid) throw ...` at the top of a JS function.
- `-90...90` is a **closed range** (includes both ends). `.contains(x)` checks if `x` is inside.
- `CLLocation` is Core Location's "a point on Earth" type, which WeatherKit expects.

### Step 4: Calling Apple (`fetch` + `WeatherService`)

```swift
WeatherService.shared.weather(for: location, including: .current)
```

- `WeatherService.shared` is a **singleton**, one shared instance, like a module-level `const client = new Client()`.
- `including: .current` picks *which* data set you want. `.current` returns `CurrentWeather`,
  `.hourly` returns `Forecast<HourWeather>`, `.daily` returns `Forecast<DayWeather>`.
  The leading dot is shorthand for an enum-like value whose type Swift already knows.
- `for:` and `including:` are **argument labels**: part of the function's name in Swift. JS has no equivalent;
  think of them as named parameters that you can't reorder.

`fetch` is our small helper:

```swift
func fetch<T>(_ operation: () async throws -> T) async throws -> T {
  do { return try await operation() }
  catch let error as Exception { throw error }                         // already an Expo error: pass it on
  catch { throw WeatherServiceException(error.localizedDescription) }  // anything else: wrap it
}
```

- `<T>` is a **generic**, same idea as TypeScript `function fetch<T>(op: () => Promise<T>): Promise<T>`.
- `do { } catch { }` is `try { } catch { }`. Swift lets you have several `catch` blocks, matched top to bottom.
- `catch let error as Exception` only matches errors of that type, like `if (e instanceof Exception)`.
- Why bother? Apple's errors have no `code` JS can check. Wrapping them gives every failure a stable
  `ERR_WEATHER_SERVICE` code, so app developers can write `if (e.code === 'ERR_WEATHER_SERVICE')`.
- The last argument is a closure, so it's written after the parentheses: `fetch { ... }`. That's **trailing closure** syntax.

### Step 5: Converting the result (`ios/WeatherRecords.swift`)

```swift
@Record
struct CurrentWeatherRecord {
  var temperature: Double
  ...
}

extension CurrentWeatherRecord {
  init(_ weather: CurrentWeather) {
    self.init(temperature: weather.temperature.converted(to: .celsius).value, ...)
  }
}
```

- Apple's `CurrentWeather` can't cross the bridge: it's full of rich Swift types.
  A record is Expo's "this struct becomes a JS object" type. With `@Record`, every stored `var` is a property.
- `@Record` is a macro. It writes the memberwise `init(temperature:...)` and the conversion to and from JS.
- A property with no default is **required** (JS must send it), `= value` makes it optional, `Double?` makes it
  nullable. Here every field is always filled, so none need defaults.
- The `init(_ weather:)` lives in an **extension** so it's added next to the macro's init instead of replacing it.
  The `_` means "no label", so you call `CurrentWeatherRecord(current)` instead of `CurrentWeatherRecord(weather: current)`.
- Before SDK 59 each field needed `@Field var temperature: Double = 0` plus an empty `init() {}`.
- `weather.temperature` is a `Measurement<UnitTemperature>`: a number *with a unit*.
  `.converted(to: .celsius).value` picks the unit and gets the plain `Double`. Same for wind (`.kilometersPerHour`).
- Dates: Swift's `Date` counts **seconds** since 1970, JS counts **milliseconds**, hence `* 1000`.
- `condition.rawValue` is the enum's string (`"mostlyCloudy"`), `condition.description` is the readable one (`"Mostly Cloudy"`).

Forecast arrays:

```swift
return hourly.forecast.prefix(count).map { HourWeatherRecord($0) }
```

- `forecast` is the array of hours. `.prefix(n)` takes the first `n` (like `.slice(0, n)`).
- `.map { HourWeatherRecord($0) }` is `.map(h => new HourWeatherRecord(h))`. `$0` is the first closure argument.
- An array of Records becomes a JS array of objects.

Optionals in the daily forecast:

```swift
var sunrise: Double?
sunrise: day.sun.sunrise.map { $0.timeIntervalSince1970 * 1000 },
```

- `Double?` means "a Double or `nil`". `nil` reaches JS as `null`.
- Calling `.map` on an **optional** runs the closure only if there's a value, otherwise it stays `nil`.
  In JS terms: `sunrise != null ? sunrise.getTime() : null`.
- Why optional? Near the poles the sun may not rise or set for weeks.

### Step 6: Errors (`ios/WeatherExceptions.swift`)

```swift
final class InvalidCoordinatesException: GenericException<(latitude: Double, longitude: Double)>, @unchecked Sendable {
  override var reason: String { "Invalid coordinates: ..." }
}
```

- Expo builds the JS error `code` from the **class name**: `InvalidCoordinatesException` → `ERR_INVALID_COORDINATES`.
  Rename the class and the code changes, so treat class names as public API.
- `GenericException<T>` carries a value (`param`) you can use in the message.
  Here `T` is a **tuple** `(latitude: Double, longitude: Double)`, a quick unnamed struct.
- `reason` is the error message JS sees in `e.message`.
- `final` = nobody can subclass it. `override` = we're replacing the parent's version.
- `@unchecked Sendable` is a Swift 6 concurrency marker: "trust me, this is safe to pass between threads".
  The parent class has it, and Swift 6.4 wants subclasses to say it again.

---

## 3. The entitlement and the config plugin

WeatherKit only answers apps that have permission. That takes two things:

1. **Apple Developer portal:** the App ID has WeatherKit ticked (in both Capabilities and App Services).
2. **The app's entitlements file:** `com.apple.developer.weatherkit = true`.

Users of your package shouldn't have to edit Xcode files by hand. `app.plugin.js` does #2 during `expo prebuild`:

```js
withEntitlementsPlist(config, (cfg) => {
  cfg.modResults['com.apple.developer.weatherkit'] = true;
  return cfg;
});
```

That's why the example's `app.json` lists `"plugins": ["../app.plugin.js"]`. Published users will write `"plugins": ["expo-apple-weatherkit"]`.
Without the portal step, calls fail with `ERR_WEATHER_SERVICE`; without the entitlement, they fail the same way.

---

## 4. Why the example app needed fixes

The Expo template (SDK 58) had 3 bugs. All are fixed here, and they're saved for the next modules:

1. **npm install failed (ERESOLVE):** the template pinned `@react-native/jest-preset` 0.88.1 but `jest-expo` needs 0.88.2.
2. **`npm run prepare` failed:** the template was missing `tsconfig.json`.
3. **"Unable to resolve expo-weatherkit (the package's first name)":** Expo's resolver for the example couldn't find the parent package.
   Fixed with `"paths"` in `example/tsconfig.json`, which points straight at `../src`.

---

## 5. Everyday commands

```bash
cd ~/Desktop/workspace/swiftio/expo-weatherkit
nvm use                            # Node 22 (from .nvmrc)

npm run prepare                    # type-check and build src/ → build/

cd example
npx expo run:ios                   # rebuild native code + open Simulator (needed after Swift changes)
npx expo start --clear             # JS only: restart Metro (enough after TypeScript changes)

open ios/expoweatherkitexample.xcworkspace   # open in Xcode
#   Swift files: Pods → Development Pods → ExpoWeatherkit. ⌘B builds.
```

Rule of thumb: **changed Swift → `npx expo run:ios`. Changed TS → just save** (Metro reloads).

---

## 6. Where these Swift ideas are in the Dojo

| Concept | Used in | Dojo world |
|---|---|---|
| `let` / `var`, types | everywhere | 1 First Steps |
| optionals, `?`, `.map` on optionals | `sunrise`, `sunset` | 2 The Optional Box |
| argument labels, `_` | `init(_ weather:)`, `weather(for:including:)` | 3 Labelled Calls |
| closures, `$0`, trailing closures | `.map { ... }`, `fetch { ... }` | 4 Closure Canyon |
| structs vs classes | Records are structs, exceptions are classes | 5 Copy or Share? |
| enums, `rawValue` | `condition.rawValue`, `.current` / `.hourly` | 6 Enum Island |
| protocols | `@Record` makes each struct conform to `Record` for you | 7 Protocol Peaks |
| `throws`, `do/catch`, `guard` | `makeLocation`, `fetch` | 8 Error Swamp |
| generics `<T>` | `fetch<T>`, `GenericException<T>` | 7 Protocol Peaks |
| `async` / `await` | every `async` `@JS` method | 9 Thread Storm |
| Expo module shape | the whole module | 11 The Bridge (final boss) |

## 7. Read more

- Expo Modules API: https://docs.expo.dev/modules/module-api/
- Expo config plugins: https://docs.expo.dev/config-plugins/introduction/
- WeatherKit (Swift): https://developer.apple.com/documentation/weatherkit
- Swift book, "The Basics" to "Error Handling": https://docs.swift.org/swift-book/
- Your primer: `../SWIFT_FOR_TS_DEVS.md`
