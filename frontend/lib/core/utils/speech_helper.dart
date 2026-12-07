import 'speech_helper_stub.dart'
    if (dart.library.js_interop) 'speech_helper_web.dart';

class SpeechHelper {
  static bool get isSupported => speechSupported();
  static void speak(String text) => speakIndonesian(text);
  static void stop() => stopSpeech();
}
