# Porting to Expo Modules API 2.0

Notes from moving this module (and then `expo-sensitive-content`, which has an event) from `definition()` to the macro-based API in Expo SDK 59
(`expo-modules-core` 59.0.6, `expo-modules-macros` 0.50.0, Xcode with iOS 27.3 Simulator), 23 Dec 2026.

The module is small: five functions (one sync, four async), four records and two exceptions.
The port took about an hour, most of it waiting for builds. The existing Maestro flow passed unchanged.

## What changed

| | Before (SDK 58) | After (SDK 59) |
|---|---|---|
| Module | `public class X: Module` with `definition()` | `@ExpoModule("Name") public final class X` |
| JS name | `Name("ExpoWeatherkit")` | the `@ExpoModule` argument |
| Sync function | `Function("isAvailable") { () -> Bool in ... }` | `@JS func isAvailable() -> Bool` |
| Async function | `AsyncFunction("get") { (a: Double) async throws -> R in ... }` | `@JS func get(a: Double) async throws -> R` |
| Record | `struct R: Record { @Field var x: Double = 0; init() {} }` | `@Record struct R { var x: Double }` |
| Exceptions | `GenericException<T>` subclasses | unchanged |
| `expo-module.config.json` | `"modules": ["ExpoWeatherkitModule"]` | unchanged |
| JS / TypeScript side | `requireOptionalNativeModule('ExpoWeatherkit')` | unchanged |

## Steps

1. Upgrade to SDK 59 and build once **before** touching Swift. The old `definition()` API still compiles,
   so any error after this point comes from the port.
2. Port the records. `@Record` records work with the old `definition()` module too, so you can migrate one
   piece at a time.
3. Port the module: remove `: Module` and `definition()`, add `@ExpoModule("YourOldName")`, and turn each
   `Function` / `AsyncFunction` closure into a method marked `@JS`.
4. Run your end-to-end tests.

## What to watch out for

- **Keep the old name.** `Name("…")` disappears from the code, and `@ExpoModule` without an argument uses the
  class name (`ExpoWeatherkitModule`). It builds with no error or warning, and at runtime JS simply doesn't find
  the module. With `requireOptionalNativeModule` that means `null`, so features quietly turn off.
  Write `@ExpoModule("ExpoWeatherkit")`.
- **Records now have required fields.** With `@Field var x: Double = 0` every field had a default. Under `@Record`,
  a property without a default is required, so a JS object that leaves it out is rejected. That doesn't matter for
  records that only go native → JS (like all of ours), but check every record JS sends *to* native.
- **Keep your own initializers in an extension.** We have `init(_ weather: CurrentWeather)` on each record. Putting
  it in an `extension` keeps the memberwise init the macro writes, and the conversion can call `self.init(...)`.
- **The class can't be checked `Sendable`.** `@ExpoModule` adds `@unchecked Sendable`, because native code calls
  the module from more than one thread. Our module has no stored state, so nothing to do; a module with state needs
  a lock or an actor.
- **Leaving out `: Module` only works without events or lifecycle hooks.** This module has neither, so the class has
  no superclass, like the example in `expo-modules-macros`' README. But `@Event` sends through an event dispatcher
  that `Module` provides: in `expo-sensitive-content`, leaving out `: Module` failed inside the macro with
  *"value of type … has no member `_eventDispatcher`"*, which doesn't say what's missing. The README's own example
  combines `@Event` with no superclass, so it wouldn't compile as written.
- **`@Event` strips a leading `on`.** A property `onProgress` is sent to JS as `progress`. If your JS listens for
  `onProgress` (as `Events("onProgress")` did), write `@Event("onProgress")`.

## Nice parts

- Each function is a normal method, so compiler errors point at the right line. In `definition()`, a long closure
  could make Swift give up with "failed to produce diagnostic" (we hit that in `expo-sensitive-content`).
- The method signature is the JS signature: no repeating the name as a string, no closure type annotations.
- Right-click a macro in Xcode › Expand Macro to see the code it generates.
- The macro compiler plugin ships prebuilt in `expo-modules-macros`, so CocoaPods builds needed no extra setup.

## Size

`ExpoWeatherkitModule.swift`: the same five functions, with no type annotations on closures.
`WeatherRecords.swift`: no `@Field`, no `= 0` defaults, no empty `init()`.
