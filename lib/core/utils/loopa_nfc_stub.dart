class LoopaNfcResult {
  final bool success;
  final bool supported;
  final String message;
  const LoopaNfcResult({required this.success, required this.supported, required this.message});
}

bool get isWebNfcSupported => false;

Future<LoopaNfcResult> writeUrlToNfcTag(String url) async {
  return const LoopaNfcResult(
    success: false,
    supported: false,
    message: 'Grabación directa Web NFC disponible en Chrome Android. Copia la URL NDEF para programarla con tu lector NFC.',
  );
}
