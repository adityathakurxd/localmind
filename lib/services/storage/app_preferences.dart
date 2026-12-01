import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai/local_model_service.dart';

/// Small settings that must survive restarts.
class AppPreferences {
  AppPreferences(this._preferences);

  static const _onboardingCompleteKey = 'onboarding_complete';

  static String _installedModelKey(ModelKind kind) =>
      'installed_model_${kind.name}';
  static String _installedModelAtKey(ModelKind kind) =>
      'installed_model_${kind.name}_at';

  static final keys = {
    _onboardingCompleteKey,
    for (final kind in ModelKind.values) ...[
      _installedModelKey(kind),
      _installedModelAtKey(kind),
    ],
  };

  final SharedPreferencesWithCache _preferences;

  static Future<AppPreferences> load() async => AppPreferences(
    await SharedPreferencesWithCache.create(
      cacheOptions: SharedPreferencesWithCacheOptions(allowList: keys),
    ),
  );

  bool get isOnboardingComplete =>
      _preferences.getBool(_onboardingCompleteKey) ?? false;

  Future<void> setOnboardingComplete() =>
      _preferences.setBool(_onboardingCompleteKey, true);

  /// File name of the installed model of this [kind], or null.
  String? installedModel(ModelKind kind) =>
      _preferences.getString(_installedModelKey(kind));

  DateTime? installedModelAt(ModelKind kind) {
    final value = _preferences.getString(_installedModelAtKey(kind));
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> setInstalledModel(
    ModelKind kind,
    String fileName, {
    DateTime? at,
  }) async {
    await _preferences.setString(_installedModelKey(kind), fileName);
    await _preferences.setString(
      _installedModelAtKey(kind),
      (at ?? DateTime.now()).toIso8601String(),
    );
  }

  Future<void> clearInstalledModel(ModelKind kind) async {
    await _preferences.remove(_installedModelKey(kind));
    await _preferences.remove(_installedModelAtKey(kind));
  }
}

/// Overridden in `main()` with the loaded instance.
final appPreferencesProvider = Provider<AppPreferences>(
  (ref) => throw UnimplementedError('appPreferencesProvider is not set'),
);
