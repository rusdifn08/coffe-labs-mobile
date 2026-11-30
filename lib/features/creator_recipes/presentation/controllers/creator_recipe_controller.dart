import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/controllers/auth_controller.dart';
import '../../data/creator_recipe_api_service.dart';
import '../../domain/creator_recipe_models.dart';

class CreatorRecipeState {
  final bool isLoading;
  final bool isPublishing;
  final bool previewOnly;
  final List<CreatorWorldRecipeModel> myRecipes;
  final List<CreatorWorldRecipeModel> worldRecipes;
  final int totalVerifiedBrews;
  final int totalCreatorExp;
  final String? lastNotice;

  const CreatorRecipeState({
    this.isLoading = false,
    this.isPublishing = false,
    this.previewOnly = false,
    this.myRecipes = const [],
    this.worldRecipes = const [],
    this.totalVerifiedBrews = 0,
    this.totalCreatorExp = 0,
    this.lastNotice,
  });

  CreatorRecipeState copyWith({
    bool? isLoading,
    bool? isPublishing,
    bool? previewOnly,
    List<CreatorWorldRecipeModel>? myRecipes,
    List<CreatorWorldRecipeModel>? worldRecipes,
    int? totalVerifiedBrews,
    int? totalCreatorExp,
    String? lastNotice,
    bool clearNotice = false,
  }) {
    return CreatorRecipeState(
      isLoading: isLoading ?? this.isLoading,
      isPublishing: isPublishing ?? this.isPublishing,
      previewOnly: previewOnly ?? this.previewOnly,
      myRecipes: myRecipes ?? this.myRecipes,
      worldRecipes: worldRecipes ?? this.worldRecipes,
      totalVerifiedBrews: totalVerifiedBrews ?? this.totalVerifiedBrews,
      totalCreatorExp: totalCreatorExp ?? this.totalCreatorExp,
      lastNotice: clearNotice ? null : (lastNotice ?? this.lastNotice),
    );
  }
}

final creatorRecipeControllerProvider =
    NotifierProvider<CreatorRecipeNotifier, CreatorRecipeState>(
  CreatorRecipeNotifier.new,
);

class CreatorRecipeNotifier extends Notifier<CreatorRecipeState> {
  bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  CreatorRecipeState build() => const CreatorRecipeState();

  Future<void> initialize({bool previewOnly = false}) async {
    state = state.copyWith(previewOnly: previewOnly);
    if (previewOnly || _isTestEnv) return;
    await refreshCatalog();
  }

  Future<void> refreshCatalog({String source = 'ALL'}) async {
    if (_isTestEnv) return;
    state = state.copyWith(isLoading: true);
    try {
      final api = ref.read(creatorRecipeApiServiceProvider);
      final world = await api.listWorldRecipes(source: source);
      var mine = state.myRecipes;
      var brews = state.totalVerifiedBrews;
      var exp = state.totalCreatorExp;
      try {
        final mineRes = await api.listMyRecipes();
        mine = mineRes.recipes;
        brews = mineRes.totalBrews;
        exp = mineRes.totalExp;
      } catch (_) {}
      state = state.copyWith(
        isLoading: false,
        worldRecipes: world,
        myRecipes: mine,
        totalVerifiedBrews: brews,
        totalCreatorExp: exp,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> publishRecipe(CreatorPublishDraft draft) async {
    state = state.copyWith(isPublishing: true);
    if (state.previewOnly || _isTestEnv) {
      final auth = ref.read(authControllerProvider).value;
      final tier = (auth?.isBusiness ?? false) || (auth?.isAdmin ?? false)
          ? 'Business'
          : 'Pro';
      final item = CreatorWorldRecipeModel(
        id: 'local-${DateTime.now().millisecondsSinceEpoch}',
        recipeSlug: draft.title.toLowerCase().replaceAll(' ', '-'),
        title: draft.title,
        subtitleTagline: draft.subtitleTagline,
        methodId: draft.methodId,
        methodDisplayName: draft.methodDisplayName,
        archetype: draft.archetype,
        coffeeDoseG: draft.coffeeDoseG,
        waterTotalMl: draft.waterTotalMl,
        brewRatio: draft.waterTotalMl / draft.coffeeDoseG,
        primaryTempC: draft.primaryTempC,
        targetGrindMicrons: draft.targetGrindMicrons,
        grindLabel: draft.grindLabel,
        targetDurationSec: draft.targetDurationSec,
        pourSteps: draft.pourSteps,
        flavorNotes: draft.flavorNotes,
        storyNotes: draft.storyNotes,
        creatorUsername: auth?.username ?? 'kreator_pro',
        creatorDisplayName: auth?.fullName ?? 'Barista Pro',
        creatorTier: tier,
        creatorCustomTitle: tier == 'Business'
            ? 'Head Roaster'
            : 'Barista Profesional',
      );
      final nextMine = [item, ...state.myRecipes];
      final nextWorld = draft.publishToWorldRecipes
          ? [item, ...state.worldRecipes]
          : state.worldRecipes;
      state = state.copyWith(
        isPublishing: false,
        myRecipes: nextMine,
        worldRecipes: nextWorld,
        lastNotice: 'Resep "${item.title}" diterbitkan ke World Recipes!',
      );
      return true;
    }

    try {
      final created = await ref
          .read(creatorRecipeApiServiceProvider)
          .publishRecipe(draft);
      state = state.copyWith(
        isPublishing: false,
        myRecipes: [created, ...state.myRecipes],
        worldRecipes: draft.publishToWorldRecipes
            ? [created, ...state.worldRecipes]
            : state.worldRecipes,
        lastNotice: 'Resep "${created.title}" resmi tayang & terindeks!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isPublishing: false,
        lastNotice: 'Validasi gagal: $e',
      );
      return false;
    }
  }

  void clearNotice() => state = state.copyWith(clearNotice: true);
}
