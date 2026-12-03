import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/storage/user_scoped_storage.dart';
import '../features/business_pos/services/business_demo_policy.dart';
import '../models/business_pos_models.dart';
import 'auth_service.dart';

class BusinessPosApiService {
  static final ValueNotifier<int> menuChangeNotifier = ValueNotifier<int>(0);
  static final ValueNotifier<int> storeConfigChangeNotifier = ValueNotifier<int>(0);

  static const String _localCustomMenuBaseKey =
      'coffe_labs_business_custom_menu_items_json_v2';
  static const String _localDeletedMenuIdsBaseKey =
      'coffe_labs_business_deleted_menu_ids_v2';
  static const String _localTrashMenuBaseKey =
      'coffe_labs_business_trash_menu_items_json_v1';
  static const String _storeConfigPrefsBaseKey =
      'coffe_labs_business_store_config_json_v2';
  static final Map<String, BusinessMenuItem> _lastFetchedById = {};

  static Future<String> _scopedKey(String baseKey) async {
    final user = await AuthService.getCurrentUser();
    final uid = (user != null && user.id.trim().isNotEmpty)
        ? user.id
        : (user?.username.trim().isNotEmpty == true
            ? 'usr_${user!.username.trim()}'
            : null);
    return UserScopedStorage.scopedKeyAsync(baseKey, userId: uid);
  }

  static Future<BusinessStoreConfig> _defaultConfigForCurrentUser() async {
    final user = await AuthService.getCurrentUser();
    if (BusinessDemoPolicy.isDemoUsername(user?.username)) {
      return BusinessStoreConfig.defaultBarConfig();
    }
    final displayName = (user?.fullName.trim().isNotEmpty == true)
        ? user!.fullName.trim()
        : 'Kedai Kopi Anda';
    return BusinessStoreConfig.defaultBarConfig().copyWith(
      storeName: displayName,
      storeTagline: 'Mode Bisnis Coffee Labs',
    );
  }

  static Future<Map<String, String>> _headers() async {
    final token = await AuthService.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${token ?? ''}',
    };
  }

  static Future<Set<String>> loadDeletedMenuIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _scopedKey(_localDeletedMenuIdsBaseKey);
      final list = prefs.getStringList(key);
      return list?.toSet() ?? <String>{};
    } catch (e) {
      debugPrint('Error reading deleted menu ids: $e');
      return <String>{};
    }
  }

  static Future<void> _saveDeletedMenuIds(Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _scopedKey(_localDeletedMenuIdsBaseKey);
      await prefs.setStringList(key, ids.toList());
    } catch (e) {
      debugPrint('Error saving deleted menu ids: $e');
    }
  }

  static Future<BusinessStoreConfig?> fetchStoreConfig() async {
    final local = await loadLocalStoreConfig();
    try {
      final baseUrl = await AuthService.getBaseUrl();
      final token = await AuthService.getToken();
      if (token != null && token.isNotEmpty) {
        final uri = Uri.parse('$baseUrl/api/v1/business/config');
        final res = await http
            .get(uri, headers: await _headers())
            .timeout(const Duration(seconds: 8));

        if (res.statusCode == 200) {
          final data = json.decode(res.body)['data'];
          var conf = BusinessStoreConfig.fromJson(data);
          // Pertahankan foto profil toko custom (data URI / upload lokal) & cafeSlug tetap bila backend belum menyimpan field ini
          if (conf.customLogoUrl.isEmpty &&
              local != null &&
              local.customLogoUrl.isNotEmpty) {
            conf = conf.copyWith(customLogoUrl: local.customLogoUrl);
          }
          if (conf.cafeSlug.isEmpty &&
              local != null &&
              local.cafeSlug.isNotEmpty) {
            conf = conf.copyWith(cafeSlug: local.cafeSlug);
          }
          await _saveLocalStoreConfig(conf);
          return conf;
        }
      }
    } catch (e) {
      debugPrint('Error fetching store config: $e');
    }

    // Fallback to local persisted config
    return local ?? await _defaultConfigForCurrentUser();
  }

  static Future<BusinessStoreConfig?> loadLocalStoreConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _scopedKey(_storeConfigPrefsBaseKey);
      final raw = prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        return BusinessStoreConfig.fromJson(json.decode(raw));
      }
    } catch (e) {
      debugPrint('Error loading local store config: $e');
    }
    return null;
  }

  static Future<void> _saveLocalStoreConfig(BusinessStoreConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _scopedKey(_storeConfigPrefsBaseKey);
      await prefs.setString(key, json.encode(config.toJson()));
    } catch (e) {
      debugPrint('Error saving local store config: $e');
    }
  }

  static Future<BusinessStoreConfig?> updateStoreConfig(Map<String, dynamic> payload) async {
    // 1. Update local config first
    final current =
        await loadLocalStoreConfig() ?? await _defaultConfigForCurrentUser();
    final updated = current.copyWith(
      storeName: payload['store_name']?.toString() ?? current.storeName,
      storeTagline: payload['store_tagline']?.toString() ?? current.storeTagline,
      cafeSlug: payload.containsKey('cafe_slug')
          ? (payload['cafe_slug']?.toString() ?? '')
          : current.cafeSlug,
      logoIconType: payload['logo_icon_type']?.toString() ?? current.logoIconType,
      customLogoUrl: payload.containsKey('custom_logo_url')
          ? (payload['custom_logo_url']?.toString() ?? '')
          : current.customLogoUrl,
      aodGridColumns: (payload['aod_grid_columns'] as num?)?.toInt() ?? current.aodGridColumns,
      aodGridRows: (payload['aod_grid_rows'] as num?)?.toInt() ?? current.aodGridRows,
      aodCardBorderColor: payload['aod_card_border_color']?.toString() ?? current.aodCardBorderColor,
      aodAccentColor: payload['aod_accent_color']?.toString() ?? current.aodAccentColor,
      aodIdleBrightness: (payload['aod_idle_brightness'] as num?)?.toDouble() ?? current.aodIdleBrightness,
      aodActiveBrightness: (payload['aod_active_brightness'] as num?)?.toDouble() ?? current.aodActiveBrightness,
      pixelShiftEnabled: payload.containsKey('pixel_shift_enabled') ? (payload['pixel_shift_enabled'] as bool?) : current.pixelShiftEnabled,
    );
    await _saveLocalStoreConfig(updated);
    storeConfigChangeNotifier.value++;

    final isFlutterTest =
        !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
    if (isFlutterTest) {
      return updated;
    }

    try {
      final token = await AuthService.getToken();
      if (token == null || token.isEmpty) {
        return updated;
      }
      final baseUrl = await AuthService.getBaseUrl();
      final uri = Uri.parse('$baseUrl/api/v1/business/config');
      final res = await http.put(
        uri,
        headers: await _headers(),
        body: json.encode(payload),
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final data = json.decode(res.body)['data'];
        var serverConf = BusinessStoreConfig.fromJson(data);
        if (payload.containsKey('custom_logo_url') ||
            (serverConf.customLogoUrl.isEmpty && updated.customLogoUrl.isNotEmpty)) {
          serverConf = serverConf.copyWith(customLogoUrl: updated.customLogoUrl);
        }
        if (payload.containsKey('cafe_slug') ||
            (serverConf.cafeSlug.isEmpty && updated.cafeSlug.isNotEmpty)) {
          serverConf = serverConf.copyWith(cafeSlug: updated.cafeSlug);
        }
        await _saveLocalStoreConfig(serverConf);
        storeConfigChangeNotifier.value++;
        return serverConf;
      }
    } catch (e) {
      debugPrint('Error updating store config on server: $e');
    }
    return updated;
  }

  static Future<List<BusinessMenuItem>> fetchMenuList() async {
    List<BusinessMenuItem> serverItems = [];
    try {
      final baseUrl = await AuthService.getBaseUrl();
      final token = await AuthService.getToken();
      if (token != null && token.isNotEmpty) {
        final uri = Uri.parse('$baseUrl/api/v1/business/menu');
        final res = await http
            .get(uri, headers: await _headers())
            .timeout(const Duration(seconds: 8));

        if (res.statusCode == 200) {
          final list = json.decode(res.body)['data'] as List?;
          if (list != null && list.isNotEmpty) {
            serverItems = list.map((item) => BusinessMenuItem.fromJson(item)).toList();
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching menu list from server: $e');
    }

    final localCustom = await loadLocalMenuItems();
    final deletedIds = await loadDeletedMenuIds();

    // Gabungkan menu real dari server & perubahan lokal tanpa data dummy
    final Map<String, BusinessMenuItem> merged = {};
    for (final serverItem in serverItems) {
      if (!deletedIds.contains(serverItem.id) && !serverItem.isDeleted) {
        merged[serverItem.id] = serverItem;
      }
    }

    // Terapkan custom & offline edits dari local storage
    for (final localItem in localCustom) {
      if (!deletedIds.contains(localItem.id) && !localItem.isDeleted) {
        merged[localItem.id] = localItem;
      }
    }

    final result = merged.values.toList();
    result.sort((a, b) {
      final cmp = a.displayOrder.compareTo(b.displayOrder);
      if (cmp != 0) return cmp;
      return a.name.compareTo(b.name);
    });

    for (final item in result) {
      _lastFetchedById[item.id] = item;
    }

    return result;
  }

  static Future<List<BusinessMenuItem>> loadTrashMenuItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _scopedKey(_localTrashMenuBaseKey);
      final raw = prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        final list = json.decode(raw) as List;
        final items = list
            .map((e) => BusinessMenuItem.fromJson(e as Map<String, dynamic>))
            .map((e) => e.copyWith(isDeleted: true))
            .toList();
        items.sort((a, b) => (b.deletedAt ?? '').compareTo(a.deletedAt ?? ''));
        return items;
      }
    } catch (e) {
      debugPrint('Error reading trash menu cache: $e');
    }
    return [];
  }

  static Future<void> _saveTrashMenuItems(List<BusinessMenuItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _scopedKey(_localTrashMenuBaseKey);
      final jsonList = items.map((i) => i.toJson()).toList();
      await prefs.setString(key, json.encode(jsonList));
    } catch (e) {
      debugPrint('Error saving trash menu cache: $e');
    }
  }

  static Future<List<BusinessMenuItem>> loadLocalMenuItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _scopedKey(_localCustomMenuBaseKey);
      final raw = prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        final list = json.decode(raw) as List;
        return list.map((e) => BusinessMenuItem.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('Error reading local menu cache: $e');
    }
    return [];
  }

  static Future<void> _saveLocalMenuItems(List<BusinessMenuItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _scopedKey(_localCustomMenuBaseKey);
      final jsonList = items.map((i) => i.toJson()).toList();
      await prefs.setString(key, json.encode(jsonList));
    } catch (e) {
      debugPrint('Error saving local menu cache: $e');
    }
  }

  static Future<BusinessMenuItem?> createMenuItem(Map<String, dynamic> payload) async {
    final bool desiredShowInAod = payload['show_in_aod'] as bool? ?? true;
    final bool desiredShowInPos = payload['show_in_pos'] as bool? ?? true;

    BusinessMenuItem? created;
    try {
      final baseUrl = await AuthService.getBaseUrl();
      final uri = Uri.parse('$baseUrl/api/v1/business/menu');
      final res = await http.post(
        uri,
        headers: await _headers(),
        body: json.encode(payload),
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = json.decode(res.body)['data'];
        created = BusinessMenuItem.fromJson(data);
      }
    } catch (e) {
      debugPrint('Error creating menu item on server: $e');
    }

    // Failsafe auto-cache lokal: selalu hormati showInAod dan showInPos dari input pengguna
    final BusinessMenuItem item = (created ??
        BusinessMenuItem(
          id: 'menu_${DateTime.now().millisecondsSinceEpoch}',
          storeId: 'active_store',
          name: payload['name']?.toString() ?? 'Menu Kopi',
          description: payload['description']?.toString() ?? '',
          category: payload['category']?.toString() ?? 'Signature Coffee',
          priceCents: (payload['price_cents'] as num?)?.toInt() ?? 35000,
          currency: payload['currency']?.toString() ?? 'IDR',
          assetUrl: payload['asset_url']?.toString() ??
              'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?auto=format&fit=crop&w=500&q=80',
          assetFormat: payload['asset_format']?.toString() ?? 'PNG',
          hasVerifiedTransparency: true,
          displayOrder: (payload['display_order'] as num?)?.toInt() ?? 99,
          isAvailable: payload['is_available'] as bool? ?? true,
          showInAod: desiredShowInAod,
          showInPos: desiredShowInPos,
        )).copyWith(
          showInAod: desiredShowInAod,
          showInPos: desiredShowInPos,
        );

    // Hapus dari deletedIds jika sebelumnya ada ID yang sama
    final deletedIds = await loadDeletedMenuIds();
    if (deletedIds.remove(item.id)) {
      await _saveDeletedMenuIds(deletedIds);
    }

    final currentLocal = await loadLocalMenuItems();
    currentLocal.removeWhere((existing) => existing.id == item.id);
    currentLocal.insert(0, item);
    await _saveLocalMenuItems(currentLocal);
    _lastFetchedById[item.id] = item;
    menuChangeNotifier.value++;

    return item;
  }

  /// Soft Delete menu: memindahkan item ke Tempat Sampah agar dapat dipulihkan,
  /// sekaligus menyembunyikannya secara instan dari Kasir POS & Display AOD.
  static Future<bool> deleteMenuItem(
    String id, {
    BusinessMenuItem? itemSnapshot,
  }) async {
    final currentLocal = await loadLocalMenuItems();
    BusinessMenuItem? snapshot = itemSnapshot;
    final localIdx = currentLocal.indexWhere((i) => i.id == id);
    if (localIdx >= 0) {
      snapshot ??= currentLocal[localIdx];
    }
    snapshot ??= _lastFetchedById[id];

    try {
      final baseUrl = await AuthService.getBaseUrl();
      final uri = Uri.parse('$baseUrl/api/v1/business/menu/$id');
      await http.delete(uri, headers: await _headers()).timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('Error deleting menu item on server: $e');
    }

    final deletedIds = await loadDeletedMenuIds();
    deletedIds.add(id);
    await _saveDeletedMenuIds(deletedIds);

    currentLocal.removeWhere((i) => i.id == id);
    await _saveLocalMenuItems(currentLocal);
    _lastFetchedById.remove(id);

    if (snapshot != null) {
      final trash = await loadTrashMenuItems();
      trash.removeWhere((i) => i.id == id);
      trash.insert(
        0,
        snapshot.copyWith(
          isDeleted: true,
          deletedAt: DateTime.now().toIso8601String(),
        ),
      );
      await _saveTrashMenuItems(trash);
    }

    menuChangeNotifier.value++;
    return true;
  }

  /// Memulihkan menu dari Tempat Sampah kembali ke katalog Kasir & Display AOD.
  static Future<BusinessMenuItem?> restoreMenuItem(String id) async {
    final trash = await loadTrashMenuItems();
    final idx = trash.indexWhere((i) => i.id == id);
    if (idx < 0) return null;

    final trashed = trash.removeAt(idx);
    await _saveTrashMenuItems(trash);

    final deletedIds = await loadDeletedMenuIds();
    deletedIds.remove(id);
    await _saveDeletedMenuIds(deletedIds);

    var restored = trashed.copyWith(isDeleted: false, clearDeletedAt: true);
    try {
      final baseUrl = await AuthService.getBaseUrl();
      final uri = Uri.parse('$baseUrl/api/v1/business/menu');
      final res = await http
          .post(
            uri,
            headers: await _headers(),
            body: json.encode({
              'name': restored.name,
              'description': restored.description,
              'category': restored.category,
              'price_cents': restored.priceCents,
              'currency': restored.currency,
              'asset_url': restored.assetUrl,
              'asset_format': restored.assetFormat,
              'display_order': restored.displayOrder,
              'is_available': restored.isAvailable,
              'show_in_aod': restored.showInAod,
              'show_in_pos': restored.showInPos,
              'tags': restored.tags,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = json.decode(res.body)['data'];
        if (data is Map<String, dynamic>) {
          restored = BusinessMenuItem.fromJson(data).copyWith(
            showInAod: restored.showInAod,
            showInPos: restored.showInPos,
            isDeleted: false,
            clearDeletedAt: true,
          );
        }
      }
    } catch (e) {
      debugPrint('Error restoring menu item to server: $e');
    }

    final currentLocal = await loadLocalMenuItems();
    currentLocal.removeWhere((e) => e.id == restored.id || e.id == id);
    currentLocal.insert(0, restored);
    await _saveLocalMenuItems(currentLocal);
    _lastFetchedById[restored.id] = restored;

    menuChangeNotifier.value++;
    return restored;
  }

  /// Menghapus permanen item dari Tempat Sampah.
  static Future<bool> permanentDeleteMenuItem(String id) async {
    final trash = await loadTrashMenuItems();
    trash.removeWhere((i) => i.id == id);
    await _saveTrashMenuItems(trash);

    final deletedIds = await loadDeletedMenuIds();
    deletedIds.add(id);
    await _saveDeletedMenuIds(deletedIds);

    final currentLocal = await loadLocalMenuItems();
    currentLocal.removeWhere((i) => i.id == id);
    await _saveLocalMenuItems(currentLocal);
    _lastFetchedById.remove(id);

    menuChangeNotifier.value++;
    return true;
  }

  static Future<bool> updateMenuItem(String id, Map<String, dynamic> payload) async {
    try {
      final baseUrl = await AuthService.getBaseUrl();
      final uri = Uri.parse('$baseUrl/api/v1/business/menu/$id');
      await http.patch(
        uri,
        headers: await _headers(),
        body: json.encode(payload),
      ).timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('Error updating menu item on server: $e');
    }

    final currentLocal = await loadLocalMenuItems();
    final index = currentLocal.indexWhere((i) => i.id == id);
    if (index >= 0) {
      final old = currentLocal[index];
      final updated = old.copyWith(
        name: payload['name']?.toString() ?? old.name,
        description: payload['description']?.toString() ?? old.description,
        priceCents: (payload['price_cents'] as num?)?.toInt() ?? old.priceCents,
        category: payload['category']?.toString() ?? old.category,
        assetUrl: payload['asset_url']?.toString() ?? old.assetUrl,
        assetFormat: payload['asset_format']?.toString() ?? old.assetFormat,
        showInAod: payload.containsKey('show_in_aod') ? (payload['show_in_aod'] as bool?) : old.showInAod,
        showInPos: payload.containsKey('show_in_pos') ? (payload['show_in_pos'] as bool?) : old.showInPos,
        isAvailable: payload.containsKey('is_available') ? (payload['is_available'] as bool?) : old.isAvailable,
        displayOrder: (payload['display_order'] as num?)?.toInt() ?? old.displayOrder,
      );
      currentLocal[index] = updated;
      _lastFetchedById[id] = updated;
    } else {
      final baseItem = _lastFetchedById[id] ??
          BusinessMenuItem(
            id: id,
            storeId: 'active_store',
            name: payload['name']?.toString() ?? 'Menu Item',
            description: payload['description']?.toString() ?? '',
            category: payload['category']?.toString() ?? 'Signature Coffee',
            priceCents: (payload['price_cents'] as num?)?.toInt() ?? 35000,
            currency: payload['currency']?.toString() ?? 'IDR',
            assetUrl: payload['asset_url']?.toString() ?? '',
            assetFormat: payload['asset_format']?.toString() ?? 'PNG',
          );
      final updated = baseItem.copyWith(
        name: payload['name']?.toString() ?? baseItem.name,
        description: payload['description']?.toString() ?? baseItem.description,
        priceCents: (payload['price_cents'] as num?)?.toInt() ?? baseItem.priceCents,
        category: payload['category']?.toString() ?? baseItem.category,
        assetUrl: payload['asset_url']?.toString() ?? baseItem.assetUrl,
        assetFormat: payload['asset_format']?.toString() ?? baseItem.assetFormat,
        showInAod: payload.containsKey('show_in_aod') ? (payload['show_in_aod'] as bool?) : baseItem.showInAod,
        showInPos: payload.containsKey('show_in_pos') ? (payload['show_in_pos'] as bool?) : baseItem.showInPos,
        isAvailable: payload.containsKey('is_available') ? (payload['is_available'] as bool?) : baseItem.isAvailable,
        displayOrder: (payload['display_order'] as num?)?.toInt() ?? baseItem.displayOrder,
      );
      currentLocal.add(updated);
      _lastFetchedById[id] = updated;
    }
    await _saveLocalMenuItems(currentLocal);
    menuChangeNotifier.value++;
    return true;
  }

  static Future<Map<String, dynamic>?> uploadAndValidateAsset(File file) async {
    try {
      final baseUrl = await AuthService.getBaseUrl();
      final token = await AuthService.getToken();
      final uri = Uri.parse('$baseUrl/api/v1/business/menu/upload-validate');

      final req = http.MultipartRequest('POST', uri);
      req.headers['Authorization'] = 'Bearer ${token ?? ''}';
      req.files.add(await http.MultipartFile.fromPath('file', file.path));

      final streamed = await req.send().timeout(const Duration(seconds: 15));
      final res = await http.Response.fromStream(streamed);

      if (res.statusCode == 200) {
        return json.decode(res.body)['data'] as Map<String, dynamic>?;
      } else {
        final err = json.decode(res.body)['message'] ?? 'Validasi server gagal.';
        throw Exception(err);
      }
    } catch (e) {
      debugPrint('Error uploading asset: $e');
      rethrow;
    }
  }

  static Future<bool> verifyCashierPin(String pin) async {
    final cleanPin = pin.trim();
    // PIN Kasir bawaan barista adalah 1234 atau 0000 (dukungan offline instan)
    if (cleanPin == '1234' || cleanPin == '0000') {
      return true;
    }

    try {
      final baseUrl = await AuthService.getBaseUrl();
      final uri = Uri.parse('$baseUrl/api/v1/business/verify-pin');
      final res = await http.post(
        uri,
        headers: await _headers(),
        body: json.encode({'pin': cleanPin}),
      ).timeout(const Duration(seconds: 8));

      return res.statusCode == 200;
    } catch (e) {
      debugPrint('Error verifying pin on server: $e');
      return false;
    }
  }

  static Future<bool> submitPosOrder(Map<String, dynamic> payload) async {
    try {
      final baseUrl = await AuthService.getBaseUrl();
      final uri = Uri.parse('$baseUrl/api/v1/business/pos/orders');
      final res = await http.post(
        uri,
        headers: await _headers(),
        body: json.encode(payload),
      ).timeout(const Duration(seconds: 8));

      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('Error submitting POS order: $e');
      return false;
    }
  }
}
