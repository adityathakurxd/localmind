import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai/local_model_service.dart';
import '../ai/speed_test.dart';

/// Small settings that must survive restarts.
class AppPreferences {
  AppPreferences(this._preferences);

  static const _onboardingCompleteKey = 'onboarding_complete';
  static const _speedTestKey = 'speed_test';
  static const _sidebarCollapsedKey = 'sidebar_collapsed';

  static String _installedModelKey(ModelKind kind) =>
      'installed_model_${kind.name}';
  static String _installedModelAtKey(ModelKind kind) =>
      'installed_model_${kind.name}_at';

  static final keys = {
    _onboardingCompleteKey,
    _speedTestKey,
    _sidebarCollapsedKey,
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

  bool get isSidebarCollapsed =>
      _preferences.getBool(_sidebarCollapsedKey) ?? false;

  Future<void> setSidebarCollapsed(bool collapsed) =>
      _preferences.setBool(_sidebarCollapsedKey, collapsed);

  /// The latest speed test, or null if none ran yet.
  SpeedTestResult? get speedTest {
    final json = _preferences.getString(_speedTestKey);
    if (json == null) return null;
    try {
      return SpeedTestResult.fromJson(jsonDecode(json) as Map<String, Object?>);
    } catch (_) {
      return null;
    }
  }

  Future<void> setSpeedTest(SpeedTestResult result) =>
      _preferences.setString(_speedTestKey, jsonEncode(result.toJson()));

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
