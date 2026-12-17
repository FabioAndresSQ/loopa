import 'dart:js_interop';
import 'dart:js_interop_unsafe';

class LoopaNfcResult {
  final bool success;
  final bool supported;
  final String message;
  const LoopaNfcResult({required this.success, required this.supported, required this.message});
}

@JS('NDEFReader')
extension type _NdefReader._(JSObject _) implements JSObject {
  external factory _NdefReader();
  external JSPromise<JSAny?> write(JSAny message);
}

bool get isWebNfcSupported {
  try {
    return globalContext.has('NDEFReader');
  } catch (_) {
    return false;
  }
}

Future<LoopaNfcResult> writeUrlToNfcTag(String url) async {
  if (!isWebNfcSupported) {
    return const LoopaNfcResult(
      success: false,
      supported: false,
      message: 'Este navegador no expone Web NFC directo (usa Chrome en Android o programa un tag NDEF URI con este enlace).',
    );
  }
  try {
    final reader = _NdefReader();
    final record = JSObject()
      ..setProperty('recordType'.toJS, 'url'.toJS)
      ..setProperty('data'.toJS, url.toJS);
    final records = JSArray<JSObject>()..add(record);
    final payload = JSObject()..setProperty('records'.toJS, records);
    await reader.write(payload).toDart;
    return const LoopaNfcResult(
      success: true,
      supported: true,
      message: '¡Etiqueta NFC grabada con el enlace de Reseñas Google!',
    );
  } catch (e) {
    return LoopaNfcResult(
      success: false,
      supported: true,
      message: 'No se pudo completar la grabación NFC: $e',
    );
  }
}
