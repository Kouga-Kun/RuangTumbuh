import 'dart:js_interop';

@JS('window.speechSynthesis')
external _SpeechSynthesis? get _speechSynthesis;

@JS('SpeechSynthesisUtterance')
extension type _SpeechSynthesisUtterance._(JSObject _) implements JSObject {
  external factory _SpeechSynthesisUtterance(String text);
  external set lang(String value);
  external set rate(num value);
  external set pitch(num value);
}

extension type _SpeechSynthesis._(JSObject _) implements JSObject {
  external void cancel();
  external void speak(_SpeechSynthesisUtterance utterance);
}

bool speechSupported() => _speechSynthesis != null;

void speakIndonesian(String text) {
  final synth = _speechSynthesis;
  if (synth == null || text.trim().isEmpty) return;
  try {
    synth.cancel();
    final utter = _SpeechSynthesisUtterance(text.trim());
    utter.lang = 'id-ID';
    utter.rate = 0.92;
    utter.pitch = 1.05;
    synth.speak(utter);
  } catch (_) {
    // Gracefully ignore browser speech restrictions
  }
}

void stopSpeech() {
  try {
    _speechSynthesis?.cancel();
  } catch (_) {}
}
