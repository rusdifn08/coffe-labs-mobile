class CreatorPourStepModel {
  final int stepNum;
  final String title;
  final int startSec;
  final int endSec;
  final double pourMl;
  final int? tempC;
  final String technique;
  final String instructionId;
  final String ttsCueText;

  const CreatorPourStepModel({
    required this.stepNum,
    required this.title,
    required this.startSec,
    required this.endSec,
    required this.pourMl,
    this.tempC,
    this.technique = 'Spiral',
    this.instructionId = '',
    this.ttsCueText = '',
  });

  factory CreatorPourStepModel.fromJson(Map<String, dynamic> j) {
    return CreatorPourStepModel(
      stepNum: ((j['step_num'] as num?) ?? 1).toInt(),
      title: (j['title'] ?? '').toString(),
      startSec: ((j['start_sec'] as num?) ?? 0).toInt(),
      endSec: ((j['end_sec'] as num?) ?? 30).toInt(),
      pourMl: ((j['pour_ml'] as num?) ?? 0).toDouble(),
      tempC: (j['temp_c'] as num?)?.toInt(),
      technique: (j['technique'] ?? 'Spiral').toString(),
      instructionId: (j['instruction_id'] ?? '').toString(),
      ttsCueText: (j['tts_cue_text'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'step_num': stepNum,
        'title': title,
        'start_sec': startSec,
        'end_sec': endSec,
        'pour_ml': pourMl,
        if (tempC != null) 'temp_c': tempC,
        'technique': technique,
        'instruction_id': instructionId,
        'tts_cue_text': ttsCueText,
      };
}

class CreatorWorldRecipeModel {
  final String id;
  final String recipeSlug;
  final int recipeVersion;
  final String title;
  final String subtitleTagline;
  final String methodId;
  final String methodDisplayName;
  final String archetype;
  final double coffeeDoseG;
  final double waterTotalMl;
  final double iceGrams;
  final double brewRatio;
  final int primaryTempC;
  final int targetGrindMicrons;
  final String grindLabel;
  final int targetDurationSec;
  final List<CreatorPourStepModel> pourSteps;
  final List<String> flavorNotes;
  final String storyNotes;
  final String publicationStatus;
  final bool isCreatorBrewVerified;
  final int verifiedBrewsCount;
  final int ratingsCount;
  final double avgTasteRating;
  final String creatorUserId;
  final String creatorUsername;
  final String creatorDisplayName;
  final String creatorTier;
  final String? creatorCustomTitle;
  final String creatorTitleIcon;
  final String? creatorAvatarUrl;

  const CreatorWorldRecipeModel({
    required this.id,
    required this.recipeSlug,
    this.recipeVersion = 1,
    required this.title,
    this.subtitleTagline = '',
    required this.methodId,
    required this.methodDisplayName,
    this.archetype = 'POUR_OVER',
    required this.coffeeDoseG,
    required this.waterTotalMl,
    this.iceGrams = 0.0,
    required this.brewRatio,
    required this.primaryTempC,
    this.targetGrindMicrons = 650,
    this.grindLabel = 'Medium-Fine',
    required this.targetDurationSec,
    this.pourSteps = const [],
    this.flavorNotes = const [],
    this.storyNotes = '',
    this.publicationStatus = 'WORLD_COMMUNITY_PUBLISHED',
    this.isCreatorBrewVerified = false,
    this.verifiedBrewsCount = 0,
    this.ratingsCount = 0,
    this.avgTasteRating = 0.0,
    this.creatorUserId = '',
    required this.creatorUsername,
    required this.creatorDisplayName,
    this.creatorTier = 'Pro',
    this.creatorCustomTitle,
    this.creatorTitleIcon = 'sparkles',
    this.creatorAvatarUrl,
  });

  factory CreatorWorldRecipeModel.fromJson(Map<String, dynamic> j) {
    final badge =
        (j['creator_badge'] as Map?)?.cast<String, dynamic>() ?? const {};
    final stepsRaw = (j['pour_steps_json'] as List? ?? const []);
    final notesRaw = (j['flavor_profile_notes'] as List? ?? const []);
    return CreatorWorldRecipeModel(
      id: (j['id'] ?? '').toString(),
      recipeSlug: (j['recipe_slug'] ?? '').toString(),
      recipeVersion: ((j['recipe_version'] as num?) ?? 1).toInt(),
      title: (j['title'] ?? '').toString(),
      subtitleTagline: (j['subtitle_tagline'] ?? '').toString(),
      methodId: (j['method_id'] ?? 'hario_v60').toString(),
      methodDisplayName: (j['method_display_name'] ?? 'Hario V60').toString(),
      archetype: (j['archetype'] ?? 'POUR_OVER').toString(),
      coffeeDoseG: ((j['coffee_dose_g'] as num?) ?? 15.0).toDouble(),
      waterTotalMl: ((j['water_total_ml'] as num?) ?? 225.0).toDouble(),
      iceGrams: ((j['ice_grams'] as num?) ?? 0.0).toDouble(),
      brewRatio: ((j['brew_ratio'] as num?) ?? 15.0).toDouble(),
      primaryTempC: ((j['primary_temp_c'] as num?) ?? 93).toInt(),
      targetGrindMicrons: ((j['target_grind_microns'] as num?) ?? 650).toInt(),
      grindLabel: (j['grind_label'] ?? 'Medium-Fine').toString(),
      targetDurationSec: ((j['target_duration_sec'] as num?) ?? 180).toInt(),
      pourSteps: stepsRaw
          .whereType<Map>()
          .map((e) => CreatorPourStepModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
      flavorNotes: notesRaw.map((e) => e.toString()).toList(),
      storyNotes: (j['creator_story_notes'] ?? '').toString(),
      publicationStatus:
          (j['publication_status'] ?? 'WORLD_COMMUNITY_PUBLISHED').toString(),
      isCreatorBrewVerified: j['is_creator_brew_verified'] == true,
      verifiedBrewsCount: ((j['verified_brews_count'] as num?) ?? 0).toInt(),
      ratingsCount: ((j['ratings_count'] as num?) ?? 0).toInt(),
      avgTasteRating: ((j['avg_taste_rating'] as num?) ?? 0.0).toDouble(),
      creatorUserId: (j['creator_user_id'] ?? '').toString(),
      creatorUsername: (j['creator_username'] ?? '').toString(),
      creatorDisplayName: (j['creator_display_name'] ?? '').toString(),
      creatorTier:
          (badge['display_tier'] ?? j['creator_tier'] ?? 'Pro').toString(),
      creatorCustomTitle: badge['custom_barista_title']?.toString(),
      creatorTitleIcon: (badge['custom_title_icon'] ?? 'sparkles').toString(),
      creatorAvatarUrl: badge['avatar_url']?.toString(),
    );
  }

  /// Adapts CreatorWorldRecipeModel to legacy `Map<String, dynamic>` expected by RecipeFeedScreen & BrewTimerScreen.
  Map<String, dynamic> toRecipeFeedMap() {
    final stepsFormatted = pourSteps
        .map((s) => {
              'step': s.stepNum,
              'title': s.title,
              'time_sec': s.startSec,
              'end_sec': s.endSec,
              'water_ml': s.pourMl.round(),
              'action': s.instructionId.isNotEmpty
                  ? s.instructionId
                  : '${s.title} (${s.pourMl.round()}ml • ${s.technique})',
              'tts_cue': s.ttsCueText,
            })
        .toList();
    return {
      'id': id,
      'title': title,
      'name': title,
      'method_id': methodId,
      'method': methodDisplayName,
      'archetype': archetype,
      'barista': creatorDisplayName,
      'creator_username': creatorUsername,
      'creator_tier': creatorTier,
      'creator_custom_title': creatorCustomTitle,
      'creator_title_icon': creatorTitleIcon,
      'verified_brews_count': verifiedBrewsCount,
      'coffee_grams': coffeeDoseG,
      'water_ml': waterTotalMl,
      'temperature_c': primaryTempC,
      'target_grind_microns': targetGrindMicrons,
      'grind_size': '$grindLabel ($targetGrindMicrons µm)',
      'total_time_sec': targetDurationSec,
      'steps': stepsFormatted,
      'tasting_notes': flavorNotes,
      'origin_category': 'Creator World Recipe',
      'description': storyNotes.isNotEmpty ? storyNotes : subtitleTagline,
      'is_creator_recipe': true,
    };
  }
}

class CreatorPublishDraft {
  final String title;
  final String subtitleTagline;
  final String methodId;
  final String methodDisplayName;
  final String archetype;
  final double coffeeDoseG;
  final double waterTotalMl;
  final int primaryTempC;
  final int targetGrindMicrons;
  final String grindLabel;
  final int targetDurationSec;
  final List<CreatorPourStepModel> pourSteps;
  final List<String> flavorNotes;
  final String storyNotes;
  final bool shareToSocialCoffee;
  final bool publishToWorldRecipes;

  const CreatorPublishDraft({
    required this.title,
    this.subtitleTagline = '',
    required this.methodId,
    required this.methodDisplayName,
    this.archetype = 'POUR_OVER',
    required this.coffeeDoseG,
    required this.waterTotalMl,
    required this.primaryTempC,
    required this.targetGrindMicrons,
    this.grindLabel = 'Medium-Fine',
    required this.targetDurationSec,
    required this.pourSteps,
    this.flavorNotes = const ['Clean Acidity', 'Sweet Finish'],
    this.storyNotes = '',
    this.shareToSocialCoffee = true,
    this.publishToWorldRecipes = true,
  });

  Map<String, dynamic> toPublishJson() => {
        'title': title.trim(),
        'subtitle_tagline': subtitleTagline.trim(),
        'method_id': methodId,
        'method_display_name': methodDisplayName,
        'archetype': archetype,
        'coffee_dose_g': coffeeDoseG,
        'water_total_ml': waterTotalMl,
        'primary_temp_c': primaryTempC,
        'target_grind_microns': targetGrindMicrons,
        'grind_label': grindLabel,
        'target_duration_sec': targetDurationSec,
        'pour_steps': pourSteps.map((e) => e.toJson()).toList(),
        'flavor_profile_notes': flavorNotes,
        'creator_story_notes': storyNotes.trim(),
        'share_to_social_coffee': shareToSocialCoffee,
        'publish_to_world_recipes': publishToWorldRecipes,
      };
}
