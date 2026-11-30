import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../seller_store/domain/seller_store_models.dart';
import '../../data/pro_studio_api_service.dart';
import '../../domain/pro_studio_models.dart';

class ProStudioState {
  final bool isLoading;
  final bool isSaving;
  final bool previewOnly;
  final ProIdentitySettings identity;
  final ProBaristaLabSettings lab;
  final List<GrinderCatalogItem> grinders;
  final String? lastNotice;

  const ProStudioState({
    this.isLoading = false,
    this.isSaving = false,
    this.previewOnly = false,
    this.identity = const ProIdentitySettings(),
    this.lab = const ProBaristaLabSettings(),
    this.grinders = kBundledGrinderCatalog,
    this.lastNotice,
  });

  ProStudioState copyWith({
    bool? isLoading,
    bool? isSaving,
    bool? previewOnly,
    ProIdentitySettings? identity,
    ProBaristaLabSettings? lab,
    List<GrinderCatalogItem>? grinders,
    String? lastNotice,
    bool clearNotice = false,
  }) {
    return ProStudioState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      previewOnly: previewOnly ?? this.previewOnly,
      identity: identity ?? this.identity,
      lab: lab ?? this.lab,
      grinders: grinders ?? this.grinders,
      lastNotice: clearNotice ? null : (lastNotice ?? this.lastNotice),
    );
  }
}

final proStudioControllerProvider =
    NotifierProvider<ProStudioNotifier, ProStudioState>(
  ProStudioNotifier.new,
);

class ProStudioNotifier extends Notifier<ProStudioState> {
  static const String _identityPrefsKey = 'pro_studio_identity_v1';
  static const String _labPrefsKey = 'pro_studio_lab_v1';

  bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  ProStudioState build() {
    Future.microtask(_hydrateLocalPrefs);
    return const ProStudioState();
  }

  Future<void> _hydrateLocalPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final idRaw = prefs.getString(_identityPrefsKey);
      final labRaw = prefs.getString(_labPrefsKey);
      var id = state.identity;
      var lab = state.lab;
      if (idRaw != null && idRaw.isNotEmpty) {
        id = ProIdentitySettings.fromJson(
          (jsonDecode(idRaw) as Map).cast<String, dynamic>(),
        );
      }
      if (labRaw != null && labRaw.isNotEmpty) {
        lab = ProBaristaLabSettings.fromJson(
          (jsonDecode(labRaw) as Map).cast<String, dynamic>(),
        );
      }
      state = state.copyWith(identity: id, lab: lab);
    } catch (_) {}
  }

  Future<void> _persistLocalPrefs(
    ProIdentitySettings id,
    ProBaristaLabSettings lab,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_identityPrefsKey, jsonEncode(id.toUpsertJson()));
      await prefs.setString(_labPrefsKey, jsonEncode(lab.toJson()));
    } catch (_) {}
  }

  Future<void> initialize({bool previewOnly = false}) async {
    state = state.copyWith(previewOnly: previewOnly);
    await _hydrateLocalPrefs();
    if (previewOnly || _isTestEnv) return;
    await refreshFromBackend();
  }

  Future<void> refreshFromBackend() async {
    if (state.previewOnly || _isTestEnv) return;
    state = state.copyWith(isLoading: true);
    try {
      final api = ref.read(proStudioApiServiceProvider);
      final results = await Future.wait([
        api.getMyIdentity().catchError((_) => state.identity),
        api.getBaristaLab().catchError((_) => state.lab),
        api.listGrinders().catchError((_) => kBundledGrinderCatalog),
      ]);
      final id = results[0] as ProIdentitySettings;
      final lab = results[1] as ProBaristaLabSettings;
      final grinders = results[2] as List<GrinderCatalogItem>;
      await _persistLocalPrefs(id, lab);
      state = state.copyWith(
        isLoading: false,
        identity: id,
        lab: lab,
        grinders: grinders.isEmpty ? kBundledGrinderCatalog : grinders,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<CompressedMediaResult?> uploadIfLive(
    CompressedMediaResult? media,
    SellerAssetBudget budget,
  ) async {
    if (media == null) return null;
    if (state.previewOnly || _isTestEnv) return media;
    try {
      return await ref
          .read(proStudioApiServiceProvider)
          .uploadCompressedAsset(media, budget);
    } catch (_) {
      return media;
    }
  }

  Future<bool> saveIdentity(ProIdentitySettings next) async {
    state = state.copyWith(isSaving: true);
    if (state.previewOnly || _isTestEnv) {
      await _persistLocalPrefs(next, state.lab);
      state = state.copyWith(
        isSaving: false,
        identity: next,
        lastNotice: 'Identitas Profil Social Coffee diperbarui!',
      );
      return true;
    }
    try {
      final saved =
          await ref.read(proStudioApiServiceProvider).updateMyIdentity(next);
      await _persistLocalPrefs(saved, state.lab);
      state = state.copyWith(
        isSaving: false,
        identity: saved,
        lastNotice: 'Identitas Social Coffee & tema tersimpan!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        lastNotice: 'Gagal menyimpan identitas: $e',
      );
      return false;
    }
  }

  Future<bool> saveLabSettings(ProBaristaLabSettings next) async {
    state = state.copyWith(isSaving: true);
    if (state.previewOnly || _isTestEnv) {
      await _persistLocalPrefs(state.identity, next);
      state = state.copyWith(
        isSaving: false,
        lab: next,
        lastNotice: 'Pengaturan Pro Barista Lab disimpan!',
      );
      return true;
    }
    try {
      final saved =
          await ref.read(proStudioApiServiceProvider).updateBaristaLab(next);
      await _persistLocalPrefs(state.identity, saved);
      state = state.copyWith(
        isSaving: false,
        lab: saved,
        lastNotice: 'Kalibrasi Grinder, Scaler & Suara TTS tersimpan!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        lastNotice: 'Gagal menyimpan lab Pro: $e',
      );
      return false;
    }
  }

  void clearNotice() => state = state.copyWith(clearNotice: true);
}
