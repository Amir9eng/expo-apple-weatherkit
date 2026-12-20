import ExpoModulesCore

public class ExpoWeatherkitModule: Module {
  public func definition() -> ModuleDefinition {
    Name("ExpoWeatherkit")

    Function("hello") {
      return "Hello world! 👋"
    }

    AsyncFunction("setValueAsync") { (value: String) in
    }
  }
}
