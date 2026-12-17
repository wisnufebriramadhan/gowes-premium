import 'package:shared_preferences/shared_preferences.dart';

/// Pembungkus tipis di atas SharedPreferences untuk penyimpanan lokal.
class StorageService {
  StorageService._(this._prefs);

  final SharedPreferences _prefs;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService._(prefs);
  }

  String? readString(String key) => _prefs.getString(key);

  Future<void> writeString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  bool readBool(String key, {bool fallback = false}) =>
      _prefs.getBool(key) ?? fallback;

  Future<void> writeBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  int readInt(String key, {int fallback = 0}) => _prefs.getInt(key) ?? fallback;

  Future<void> writeInt(String key, int value) async {
    await _prefs.setInt(key, value);
  }

  double readDouble(String key, {double fallback = 0}) =>
      _prefs.getDouble(key) ?? fallback;

  Future<void> writeDouble(String key, double value) async {
    await _prefs.setDouble(key, value);
  }
}
