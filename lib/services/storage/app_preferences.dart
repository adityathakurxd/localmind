import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small settings that must survive restarts.
class AppPreferences {
  AppPreferences(this._preferences);

  static const _onboardingCompleteKey = 'onboarding_complete';
  static const _installedModelKey = 'installed_model';
  static const _installedModelAtKey = 'installed_model_at';

  static const keys = {
    _onboardingCompleteKey,
    _installedModelKey,
    _installedModelAtKey,
  };

  final SharedPreferencesWithCache _preferences;

  static Future<AppPreferences> load() async => AppPreferences(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(allowList: keys),
    ),
  );

  bool get isOnboardingComplete =>
      _preferences.getBool(_onboardingCompleteKey) ?? false;

  Future<void> setOnboardingComplete() =>
      _preferences.setBool(_onboardingCompleteKey, true);

  /// File name of the model the user installed, or null.
  String? get installedModel => _preferences.getString(_installedModelKey);

  DateTime? get installedModelAt {
    final value = _preferences.getString(_installedModelAtKey);
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> setInstalledModel(String fileName, {DateTime? at}) async {
    await _preferences.setString(_installedModelKey, fileName);
    await _preferences.setString(
      _installedModelAtKey,
      (at ?? DateTime.now()).toIso8601String(),
    );
  }

  Future<void> clearInstalledModel() async {
    await _preferences.remove(_installedModelKey);
    await _preferences.remove(_installedModelAtKey);
  }
}

/// Overridden in `main()` with the loaded instance.
final appPreferencesProvider = Provider<AppPreferences>(
  (ref) => throw UnimplementedError('appPreferencesProvider is not set'),
);
