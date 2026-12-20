import { registerWebModule, NativeModule } from 'expo';

// ExpoWeatherkitModule is not available on the web platform.
class ExpoWeatherkitModule extends NativeModule<{}> {}

export default registerWebModule(ExpoWeatherkitModule, 'ExpoWeatherkitModule');
