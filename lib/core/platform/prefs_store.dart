import 'package:shared_preferences/shared_preferences.dart';
import 'package:zad_core/zad_core.dart';

/// SharedPreferences-backed [KeyValueStore]. All personal data stays on the device.
class PrefsStore implements KeyValueStore {
  PrefsStore(this._p);
  final SharedPreferences _p;

  static Future<PrefsStore> open() async =>
      PrefsStore(await SharedPreferences.getInstance());

  @override
  String? read(String key) => _p.getString(key);
  @override
  Future<void> write(String key, String value) => _p.setString(key, value);
  @override
  Future<void> delete(String key) => _p.remove(key);
  @override
  Iterable<String> get keys => _p.getKeys();
}
