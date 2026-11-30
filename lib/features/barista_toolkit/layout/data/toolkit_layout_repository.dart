import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/storage/user_scoped_storage.dart';
import '../domain/toolkit_layout_engine.dart';
import '../domain/toolkit_layout_models.dart';

/// Persists Barista Toolkit layout configurations per-user via [UserScopedStorage].
class ToolkitLayoutRepository {
  static const String storageBaseKey = 'coffeehub_barista_toolkit_layout_v2';

  const ToolkitLayoutRepository();

  Future<ToolkitLayoutConfig> load({String? userId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await UserScopedStorage.scopedKeyAsync(
        storageBaseKey,
        userId: userId,
        prefs: prefs,
      );
      final raw = prefs.getString(key);
      if (raw == null || raw.trim().isEmpty) {
        return ToolkitLayoutConfig.defaults();
      }
      final decoded = json.decode(raw);
      if (decoded is! Map) {
        return ToolkitLayoutConfig.defaults();
      }
      final parsed =
          ToolkitLayoutConfig.fromJson(Map<String, dynamic>.from(decoded));
      return ToolkitLayoutEngine.reconcile(parsed);
    } catch (_) {
      return ToolkitLayoutConfig.defaults();
    }
  }

  Future<void> save(ToolkitLayoutConfig config, {String? userId}) async {
    final reconciled = ToolkitLayoutEngine.reconcile(config);
    final prefs = await SharedPreferences.getInstance();
    final key = await UserScopedStorage.scopedKeyAsync(
      storageBaseKey,
      userId: userId,
      prefs: prefs,
    );
    await prefs.setString(key, json.encode(reconciled.toJson()));
  }

  Future<void> clear({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final key = await UserScopedStorage.scopedKeyAsync(
      storageBaseKey,
      userId: userId,
      prefs: prefs,
    );
    await prefs.remove(key);
  }
}
