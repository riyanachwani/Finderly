import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App settings that outlive a session: theme and default search radius.
///
/// Replaces the old ThemeModel, whose toggle changed the mode without
/// notifying listeners, so the app never switched theme.
class SettingsController extends ChangeNotifier {
  static const _themeKey = 'settings.themeMode';
  static const _radiusKey = 'settings.radius';
  static const _onboardedKey = 'settings.onboarded';

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  int _defaultRadius = 1500;
  int get defaultRadius => _defaultRadius;

  bool _onboarded = false;

  /// Whether the user has passed the landing screen before.
  bool get onboarded => _onboarded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == prefs.getString(_themeKey),
      orElse: () => ThemeMode.system,
    );
    _defaultRadius = prefs.getInt(_radiusKey) ?? 1500;
    _onboarded = prefs.getBool(_onboardedKey) ?? false;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<void> setDefaultRadius(int meters) async {
    if (meters == _defaultRadius) return;
    _defaultRadius = meters;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_radiusKey, meters);
  }

  Future<void> markOnboarded() async {
    if (_onboarded) return;
    _onboarded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardedKey, true);
  }
}
