import 'dart:io';

String _storagePath(String key) {
  final home = Platform.environment['LOCALAPPDATA'] ??
      Platform.environment['HOME'] ??
      Directory.systemTemp.path;
  final dir = Directory('$home${Platform.pathSeparator}.loopa_cache');
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }
  final safeKey = key.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  return '${dir.path}${Platform.pathSeparator}$safeKey.json';
}

Future<String?> readLocalValue(String key) async {
  try {
    final file = File(_storagePath(key));
    if (!await file.exists()) return null;
    return await file.readAsString();
  } catch (_) {
    return null;
  }
}

Future<void> writeLocalValue(String key, String value) async {
  try {
    final file = File(_storagePath(key));
    await file.writeAsString(value, flush: true);
  } catch (_) {}
}

Future<void> removeLocalValue(String key) async {
  try {
    final file = File(_storagePath(key));
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}
