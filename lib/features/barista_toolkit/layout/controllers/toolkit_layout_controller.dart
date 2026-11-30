import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/user_scoped_storage.dart';
import '../data/toolkit_layout_repository.dart';
import '../domain/toolkit_layout_engine.dart';
import '../domain/toolkit_layout_models.dart';

@immutable
class ToolkitLayoutState {
  static const int maxUndoHistory = 30;

  final ToolkitLayoutConfig config;
  final List<ToolkitLayoutConfig> undoStack;
  final List<ToolkitLayoutConfig> redoStack;
  final bool isLoaded;
  final String? lastNotice;

  const ToolkitLayoutState({
    required this.config,
    this.undoStack = const [],
    this.redoStack = const [],
    this.isLoaded = false,
    this.lastNotice,
  });

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  ToolkitLayoutState copyWith({
    ToolkitLayoutConfig? config,
    List<ToolkitLayoutConfig>? undoStack,
    List<ToolkitLayoutConfig>? redoStack,
    bool? isLoaded,
    String? lastNotice,
    bool clearNotice = false,
  }) {
    return ToolkitLayoutState(
      config: config ?? this.config,
      undoStack: undoStack ?? this.undoStack,
      redoStack: redoStack ?? this.redoStack,
      isLoaded: isLoaded ?? this.isLoaded,
      lastNotice: clearNotice ? null : (lastNotice ?? this.lastNotice),
    );
  }
}

final toolkitLayoutRepositoryProvider = Provider<ToolkitLayoutRepository>(
  (ref) => const ToolkitLayoutRepository(),
);

class ToolkitLayoutController extends Notifier<ToolkitLayoutState> {
  int _generation = 0;
  bool _disposed = false;

  ToolkitLayoutRepository get _repository =>
      ref.read(toolkitLayoutRepositoryProvider);

  @override
  ToolkitLayoutState build() {
    _disposed = false;
    void onUserChanged() {
      if (_disposed) return;
      unawaited(reload(userId: UserScopedStorage.activeUserId));
    }

    UserScopedStorage.activeUserIdNotifier.addListener(onUserChanged);
    ref.onDispose(() {
      _disposed = true;
      UserScopedStorage.activeUserIdNotifier.removeListener(onUserChanged);
    });

    Future.microtask(() => reload());
    return ToolkitLayoutState(
      config: ToolkitLayoutConfig.defaults(),
      isLoaded: false,
    );
  }

  Future<void> reload({String? userId}) async {
    final opGen = ++_generation;
    final loaded = await _repository.load(userId: userId);
    if (_disposed || opGen != _generation) return;
    state = ToolkitLayoutState(
      config: loaded,
      undoStack: const [],
      redoStack: const [],
      isLoaded: true,
      lastNotice: null,
    );
  }

  Future<void> _persist(ToolkitLayoutConfig config) async {
    try {
      await _repository.save(config);
    } catch (_) {}
  }

  void _commit(ToolkitLayoutMutationResult result) {
    if (!result.changed) {
      if (result.notice != null) {
        state = state.copyWith(lastNotice: result.notice);
      }
      return;
    }

    final nextUndo = List<ToolkitLayoutConfig>.from(state.undoStack)
      ..add(state.config);
    if (nextUndo.length > ToolkitLayoutState.maxUndoHistory) {
      nextUndo.removeAt(0);
    }

    _generation++;
    state = ToolkitLayoutState(
      config: result.config,
      undoStack: List<ToolkitLayoutConfig>.unmodifiable(nextUndo),
      redoStack: const [],
      isLoaded: true,
      lastNotice: result.notice,
    );
    unawaited(_persist(result.config));
  }

  void reorderSections(int oldIndex, int targetIndex) {
    _commit(
      ToolkitLayoutEngine.reorderSections(
        state.config,
        oldIndex,
        targetIndex,
      ),
    );
  }

  void moveSectionStep(String sectionId, int delta) {
    _commit(
      ToolkitLayoutEngine.moveSectionStep(
        state.config,
        sectionId,
        delta,
      ),
    );
  }

  void toggleSectionVisibility(String sectionId) {
    _commit(
      ToolkitLayoutEngine.toggleSectionVisibility(
        state.config,
        sectionId,
      ),
    );
  }

  void toggleSectionCollapsed(String sectionId) {
    _commit(
      ToolkitLayoutEngine.toggleSectionCollapsed(
        state.config,
        sectionId,
      ),
    );
  }

  void reorderItemInSection(
    String sectionId,
    int oldIndex,
    int targetIndex,
  ) {
    _commit(
      ToolkitLayoutEngine.reorderItemInSection(
        state.config,
        sectionId,
        oldIndex,
        targetIndex,
      ),
    );
  }

  void moveItemStepInSection(
    String sectionId,
    String featureKey,
    int delta,
  ) {
    _commit(
      ToolkitLayoutEngine.moveItemStepInSection(
        state.config,
        sectionId,
        featureKey,
        delta,
      ),
    );
  }

  void moveItemToSection(
    String featureKey,
    String targetSectionId, {
    int? targetIndex,
  }) {
    _commit(
      ToolkitLayoutEngine.moveItemToSection(
        state.config,
        featureKey,
        targetSectionId,
        targetIndex: targetIndex,
      ),
    );
  }

  void togglePinItem(String featureKey) {
    _commit(ToolkitLayoutEngine.togglePinItem(state.config, featureKey));
  }

  void reorderPinnedItems(int oldIndex, int targetIndex) {
    _commit(
      ToolkitLayoutEngine.reorderPinnedItems(
        state.config,
        oldIndex,
        targetIndex,
      ),
    );
  }

  void toggleHideItem(String featureKey) {
    _commit(ToolkitLayoutEngine.toggleHideItem(state.config, featureKey));
  }

  void showAllHidden() {
    _commit(ToolkitLayoutEngine.showAllHidden(state.config));
  }

  void sortSectionAlphabetically(
    String sectionId,
    Map<String, String> titleByKey,
  ) {
    _commit(
      ToolkitLayoutEngine.sortSectionAlphabetically(
        state.config,
        sectionId,
        titleByKey,
      ),
    );
  }

  void setGridDensity(ToolkitGridDensity density) {
    _commit(ToolkitLayoutEngine.setGridDensity(state.config, density));
  }

  void setShowBanner(bool showBanner) {
    _commit(ToolkitLayoutEngine.setShowBanner(state.config, showBanner));
  }

  void applyPreset(ToolkitPresetId preset) {
    _commit(ToolkitLayoutEngine.applyPreset(state.config, preset));
  }

  void resetToDefault() {
    _commit(
      ToolkitLayoutEngine.applyPreset(
        state.config,
        ToolkitPresetId.standard,
      ),
    );
  }

  void undo() {
    if (!state.canUndo) return;
    final nextUndo = List<ToolkitLayoutConfig>.from(state.undoStack);
    final restored = nextUndo.removeLast();
    final nextRedo = List<ToolkitLayoutConfig>.from(state.redoStack)
      ..add(state.config);
    _generation++;
    state = ToolkitLayoutState(
      config: restored,
      undoStack: List<ToolkitLayoutConfig>.unmodifiable(nextUndo),
      redoStack: List<ToolkitLayoutConfig>.unmodifiable(nextRedo),
      isLoaded: true,
      lastNotice: null,
    );
    unawaited(_persist(restored));
  }

  void redo() {
    if (!state.canRedo) return;
    final nextRedo = List<ToolkitLayoutConfig>.from(state.redoStack);
    final restored = nextRedo.removeLast();
    final nextUndo = List<ToolkitLayoutConfig>.from(state.undoStack)
      ..add(state.config);
    _generation++;
    state = ToolkitLayoutState(
      config: restored,
      undoStack: List<ToolkitLayoutConfig>.unmodifiable(nextUndo),
      redoStack: List<ToolkitLayoutConfig>.unmodifiable(nextRedo),
      isLoaded: true,
      lastNotice: null,
    );
    unawaited(_persist(restored));
  }

  String exportBackupJson() => ToolkitLayoutEngine.encodeBackupJson(state.config);

  bool importBackupJson(String rawJson) {
    try {
      final imported = ToolkitLayoutEngine.decodeBackupJson(rawJson);
      _commit(
        ToolkitLayoutMutationResult(
          config: imported,
          changed: !imported.structurallyEquals(state.config),
          notice: 'Tata letak berhasil diimpor.',
        ),
      );
      return true;
    } on FormatException catch (e) {
      state = state.copyWith(lastNotice: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(lastNotice: 'JSON konfigurasi tidak valid.');
      return false;
    }
  }

  void clearNotice() {
    if (state.lastNotice != null) {
      state = state.copyWith(clearNotice: true);
    }
  }
}

final toolkitLayoutProvider =
    NotifierProvider<ToolkitLayoutController, ToolkitLayoutState>(
  ToolkitLayoutController.new,
);
