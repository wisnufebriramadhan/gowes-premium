import 'package:flutter/material.dart';

import '../theme.dart';
import 'storage_service.dart';

/// Preferensi pengguna: tema, satuan, gaya peta, simulasi GPS.
class SettingsController extends ChangeNotifier {
  SettingsController(this._storage)
      : _themeMode = _readThemeMode(_storage),
        _useMiles = _storage.readBool(_kUseMiles),
        _mapStyleIndex = _storage.readInt(_kMapStyle),
        _simulate = _storage.readBool(_kSimulate),
        _weeklyGoalKm = _storage.readInt(_kWeeklyGoal, fallback: 100);

  static const String _kTheme = 'settings.themeMode';
  static const String _kUseMiles = 'settings.useMiles';
  static const String _kMapStyle = 'settings.mapStyle';
  static const String _kSimulate = 'settings.simulate';
  static const String _kWeeklyGoal = 'settings.weeklyGoalKm';

  final StorageService _storage;

  ThemeMode _themeMode;
  bool _useMiles;
  int _mapStyleIndex;
  bool _simulate;
  int _weeklyGoalKm;

  ThemeMode get themeMode => _themeMode;
  bool get useMiles => _useMiles;
  int get mapStyleIndex => _mapStyleIndex;
  bool get simulate => _simulate;
  int get weeklyGoalKm => _weeklyGoalKm;

  static ThemeMode _readThemeMode(StorageService storage) {
    switch (storage.readInt(_kTheme)) {
      case 1:
        return ThemeMode.light;
      case 2:
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final value = switch (mode) {
      ThemeMode.light => 1,
      ThemeMode.dark => 2,
      ThemeMode.system => 0,
    };
    await _storage.writeInt(_kTheme, value);
  }

  Future<void> setUseMiles(bool value) async {
    if (_useMiles == value) return;
    _useMiles = value;
    notifyListeners();
    await _storage.writeBool(_kUseMiles, value);
  }

  Future<void> setMapStyle(int index) async {
    if (_mapStyleIndex == index) return;
    _mapStyleIndex = index;
    notifyListeners();
    await _storage.writeInt(_kMapStyle, index);
  }

  Future<void> setSimulate(bool value) async {
    if (_simulate == value) return;
    _simulate = value;
    notifyListeners();
    await _storage.writeBool(_kSimulate, value);
  }

  Future<void> setWeeklyGoalKm(int value) async {
    final clamped = value.clamp(20, 500);
    if (_weeklyGoalKm == clamped) return;
    _weeklyGoalKm = clamped;
    notifyListeners();
    await _storage.writeInt(_kWeeklyGoal, clamped);
  }

  Color get accent => AppColors.lime;
}
