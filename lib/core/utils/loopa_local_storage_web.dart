import 'dart:js_interop';

@JS('window.localStorage.getItem')
external JSString? _lsGetItem(String key);

@JS('window.localStorage.setItem')
external void _lsSetItem(String key, String value);

@JS('window.localStorage.removeItem')
external void _lsRemoveItem(String key);

Future<String?> readLocalValue(String key) async {
  try {
    return _lsGetItem(key)?.toDart;
  } catch (_) {
    return null;
  }
}

Future<void> writeLocalValue(String key, String value) async {
  try {
    _lsSetItem(key, value);
  } catch (_) {}
}

Future<void> removeLocalValue(String key) async {
  try {
    _lsRemoveItem(key);
  } catch (_) {}
}
