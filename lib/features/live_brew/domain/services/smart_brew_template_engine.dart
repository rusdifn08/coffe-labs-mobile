import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Enam preset template resep pintar pada Live Brew:
/// 5 profil berbasis analisis seluruh katalog resep + 1 filter Resep Saya (custom bar).
enum SmartBrewTemplateProfile {
  original(
    key: 'original',
    labelId: 'Resep Template',
    taglineId: 'Juara Dunia & Klasik',
    icon: Icons.auto_stories_rounded,
    accentColor: Color(0xFF78350F),
  ),
  brightAcid(
    key: 'bright_acid',
    labelId: 'Lebih Asem',
    taglineId: 'Cerah, Floral & Juicy',
    icon: Icons.wb_sunny_rounded,
    accentColor: Color(0xFFEA580C),
  ),
  sweet(
    key: 'sweet',
    labelId: 'Lebih Manis',
    taglineId: 'Manis, Honey & Karamel',
    icon: Icons.water_drop_rounded,
    accentColor: Color(0xFFD97706),
  ),
  heavyBody(
    key: 'heavy_body',
    labelId: 'Body Tebal',
    taglineId: 'Pekat, Creamy & Syrupy',
    icon: Icons.coffee_rounded,
    accentColor: Color(0xFF5B371E),
  ),
  balanced(
    key: 'balanced',
    labelId: 'Balance',
    taglineId: 'Harmoni Asam-Manis-Body',
    icon: Icons.balance_rounded,
    accentColor: Color(0xFF15803D),
  ),
  myRecipes(
    key: 'my_recipes',
    labelId: 'Resep Saya',
    taglineId: 'Racikan Custom Bar Sendiri',
    icon: Icons.edit_note_rounded,
    accentColor: Color(0xFF0F766E),
  );

  final String key;
  final String labelId;
  final String taglineId;
  final IconData icon;
  final Color accentColor;

  const SmartBrewTemplateProfile({
    required this.key,
    required this.labelId,
    required this.taglineId,
    required this.icon,
    required this.accentColor,
  });

  static SmartBrewTemplateProfile fromKey(String? raw) {
    final norm = (raw ?? '').trim().toLowerCase();
    for (final val in values) {
      if (val.key == norm) return val;
    }
    return SmartBrewTemplateProfile.original;
  }
}

class SmartBrewTemplateResult {
  final SmartBrewTemplateProfile profile;
  final String recommendedMachine;
  final String recommendedGrind;
  final double tunedTempC;
  final double tunedDoseG;
  final double tunedWaterMl;
  final int tunedTotalSeconds;
  final String ratioLabel;
  final String beanContextSummary;
  final String adaptationNote;
  final Map<String, dynamic> tunedRecipe;

  const SmartBrewTemplateResult({
    required this.profile,
    required this.recommendedMachine,
    required this.recommendedGrind,
    required this.tunedTempC,
    required this.tunedDoseG,
    required this.tunedWaterMl,
    required this.tunedTotalSeconds,
    required this.ratioLabel,
    required this.beanContextSummary,
    required this.adaptationNote,
    required this.tunedRecipe,
  });
}

class SmartBrewTemplateEngine {
  SmartBrewTemplateEngine._();

  /// Identifies recipes truly created by the bar/user rather than seeded catalog.
  static bool isCustomBarRecipe(Map<String, dynamic> recipe) =>
      recipe['isCustom'] == true;

  static bool _isEligibleManualBrew(Map<String, dynamic> recipe) {
    final cat = (recipe['category'] ?? '').toString().toLowerCase();
    final method = (recipe['method'] ?? '').toString().toLowerCase();
    final title = (recipe['title'] ?? '').toString().toLowerCase();
    if (cat.contains('minimarket') ||
        method == 'instant' ||
        title.contains('indocafe') ||
        title.contains('nescafe') ||
        title.contains('good day') ||
        title.contains('kopiko')) {
      return false;
    }
    if (cat.contains('milk based') ||
        title.contains('cappuccino') ||
        title.contains('latte') ||
        title.contains('macchiato') ||
        title.contains('mocha')) {
      return false;
    }
    return true;
  }

  /// Analyzes the entire recipe catalog and partitions manual-brew recipes
  /// across the 5 flavor/style templates plus `myRecipes`. Returns 5–6 diverse
  /// tailored recipes for [profile].
  static List<Map<String, dynamic>> recommendCatalogRecipes({
    required SmartBrewTemplateProfile profile,
    required List<Map<String, dynamic>> catalog,
    required Map<String, dynamic>? bean,
    int limit = 6,
  }) {
    if (profile == SmartBrewTemplateProfile.myRecipes) {
      final customs = <Map<String, dynamic>>[];
      final seen = <String>{};
      for (final r in catalog.reversed) {
        if (!isCustomBarRecipe(r)) continue;
        final key = (r['title'] ?? '').toString().trim().toLowerCase();
        if (key.isEmpty || !seen.add(key)) continue;
        customs.add(Map<String, dynamic>.from(r));
        if (customs.length >= limit) break;
      }
      return customs;
    }

    final manualPool = <Map<String, dynamic>>[];
    final seenTitles = <String>{};
    for (final raw in catalog) {
      if (isCustomBarRecipe(raw)) continue;
      if (!_isEligibleManualBrew(raw)) continue;
      final key = (raw['title'] ?? '').toString().trim().toLowerCase();
      if (key.isEmpty || !seenTitles.add(key)) continue;
      manualPool.add(Map<String, dynamic>.from(raw));
    }

    if (profile == SmartBrewTemplateProfile.original) {
      // Classic World Championship showcase prioritizing diverse craft drippers.
      final filtered = manualPool.where((r) {
        final m = '${r['method'] ?? ''} ${r['category'] ?? ''}'.toLowerCase();
        return !m.contains('espresso');
      }).toList();
      final source = filtered.isNotEmpty ? filtered : manualPool;
      return source.take(limit).toList();
    }

    final beanInfo = _parseBeanProfile(bean);
    final scored = <_ScoredRecipeEntry>[];
    for (int i = 0; i < manualPool.length; i++) {
      scored.add(
        _scoreRecipeAcrossAxes(
          recipe: manualPool[i],
          index: i,
          beanInfo: beanInfo,
        ),
      );
    }

    final primaryMatches =
        scored.where((e) => e.dominantProfile == profile).toList();
    final fallbackPool =
        scored.where((e) => e.dominantProfile != profile).toList();

    primaryMatches.sort(
      (a, b) => b.marginFor(profile).compareTo(a.marginFor(profile)),
    );
    fallbackPool.sort(
      (a, b) => b.scoreFor(profile).compareTo(a.scoreFor(profile)),
    );

    final picked = <Map<String, dynamic>>[];
    final usedAuthors = <String, int>{};

    void takeFrom(List<_ScoredRecipeEntry> source, {required bool capAuthor}) {
      for (final entry in source) {
        if (picked.length >= limit) break;
        final author =
            (entry.recipe['author'] ?? '').toString().trim().toLowerCase();
        final authorCount = usedAuthors[author] ?? 0;
        if (capAuthor && author.isNotEmpty && authorCount >= 2) continue;
        final already = picked.any(
          (p) =>
              (p['title'] ?? '').toString().trim().toLowerCase() ==
              (entry.recipe['title'] ?? '').toString().trim().toLowerCase(),
        );
        if (already) continue;
        picked.add(entry.recipe);
        usedAuthors[author] = authorCount + 1;
      }
    }

    takeFrom(primaryMatches, capAuthor: true);
    if (picked.length < limit) {
      takeFrom(primaryMatches, capAuthor: false);
    }
    if (picked.length < limit) {
      takeFrom(fallbackPool, capAuthor: true);
    }
    if (picked.length < limit) {
      takeFrom(fallbackPool, capAuthor: false);
    }
    return picked;
  }

  static _ScoredRecipeEntry _scoreRecipeAcrossAxes({
    required Map<String, dynamic> recipe,
    required int index,
    required _BeanCharacterization beanInfo,
  }) {
    final title = (recipe['title'] ?? '').toString().toLowerCase();
    final desc = (recipe['description'] ?? '').toString().toLowerCase();
    final method = '${recipe['method'] ?? ''} ${recipe['category'] ?? ''}'
        .toLowerCase();
    final beanText = '${recipe['beanName'] ?? ''} ${recipe['process'] ?? ''} '
            '${recipe['variety'] ?? ''}'
        .toLowerCase();
    final stepsRaw = recipe['steps'];
    final steps = stepsRaw is List ? stepsRaw : const [];
    final stepsText = steps
        .map((s) => s is Map ? '${s['title'] ?? ''} ${s['instruction'] ?? ''}' : '')
        .join(' ')
        .toLowerCase();
    final text = '$title $desc $method $beanText $stepsText';

    double acid = 0.0;
    double sweet = 0.0;
    double body = 0.0;
    double balance = 0.0;

    int hits(List<String> keys) {
      var c = 0;
      for (final k in keys) {
        if (text.contains(k)) c++;
      }
      return c;
    }

    acid += hits(const [
          'asam',
          'acidity',
          'acid',
          'bright',
          'cerah',
          'citrus',
          'jeruk',
          'lemon',
          'lime',
          'floral',
          'bunga',
          'jasmine',
          'bergamot',
          'juicy',
          'crisp',
          'jernih',
          'clarity',
          'clean',
          'bersih',
          'tea-like',
          'geisha',
          'gesha',
          'kenya',
          'sl28',
          'sl-28',
          'pepaya',
          'markisa',
          'berry',
          'washed',
          'fines',
          'high-flow',
          'light roast',
          'dingin',
        ]) *
        2.4;

    sweet += hits(const [
          'manis',
          'sweet',
          'sweetness',
          'karamel',
          'caramel',
          'madu',
          'honey',
          'gula',
          'palm',
          'ripe',
          'matang',
          'mangga',
          'mango',
          'aprikot',
          'peach',
          'stroberi',
          'vanilla',
          'natural',
          'anaerobic',
          'carbonic',
          'osmotik',
          'osmotic',
          'mulberry',
          'nekisse',
          'fruity',
          'buah',
        ]) *
        2.5;

    body += hits(const [
          'body',
          'tebal',
          'kental',
          'sirup',
          'syrup',
          'syrupy',
          'sutra',
          'creamy',
          'pekat',
          'heavy',
          'rich',
          'cokelat',
          'chocolate',
          'cocoa',
          'kakao',
          'nutty',
          'kacang',
          'wet-hulled',
          'giling basah',
          'immersion',
          'metal filter',
          'tekstur',
          'super kasar',
          '10 kali',
          'multi-pour',
          'ristretto',
          'bold',
          'full',
          'ekstraksi kuat',
        ]) *
        2.7;

    balance += hits(const [
          'seimbang',
          'balance',
          'balanced',
          'harmoni',
          'harmony',
          'smooth',
          'lembut',
          'halus',
          'all-rounder',
          'klasik',
          'classic',
          'hoffmann',
          'rao',
          'kalita',
          'flat-bottom',
          'merata',
          'standar',
        ]) *
        2.5;

    final dose = _readPositiveDouble(recipe['coffeeWeightGrams'], fallback: 15.0);
    final water =
        _readPositiveDouble(recipe['totalWaterWeightGrams'], fallback: 225.0);
    final temp =
        _readPositiveDouble(recipe['waterTempCelsius'], fallback: 92.0);
    final ratio = dose > 0 ? (water / dose) : 15.0;

    // Physics signals
    if (ratio <= 14.3) {
      body += 6.5;
    } else if (ratio <= 15.1) {
      body += 3.0;
      sweet += 2.2;
    } else if (ratio <= 16.0) {
      balance += 3.2;
      sweet += 2.0;
    } else {
      acid += 4.2;
      balance += 1.8;
    }

    if (temp >= 93.0) {
      acid += 3.2;
    } else if (temp >= 89.0) {
      sweet += 2.2;
      balance += 3.0;
    } else {
      body += 3.0;
      sweet += 2.0;
    }

    if (method.contains('french press') ||
        method.contains('aeropress') ||
        method.contains('moka') ||
        method.contains('phin') ||
        method.contains('tubruk') ||
        method.contains('clever') ||
        method.contains('syphon')) {
      body += 5.5;
    } else if (method.contains('switch')) {
      body += 4.0;
      sweet += 2.2;
    } else if (method.contains('kalita')) {
      sweet += 3.2;
      balance += 3.5;
    } else if (method.contains('chemex') || method.contains('origami')) {
      acid += 3.5;
      balance += 1.5;
    } else if (method.contains('v60')) {
      acid += 2.0;
      balance += 2.0;
    }

    if (steps.length >= 5) {
      body += 3.2;
      sweet += 1.5;
    } else if (steps.length == 3 || steps.length == 4) {
      balance += 2.2;
    } else if (steps.length <= 2) {
      body += 2.2;
    }

    // Gentle bean compatibility tilt without erasing recipe character.
    if (beanInfo.isLight) acid += 0.8;
    if (beanInfo.isNaturalOrHoney) sweet += 0.8;
    if (beanInfo.isWetHulled || beanInfo.isDark) body += 0.8;

    // Deterministic tie-breaker spread so neutral seeded recipes partition cleanly.
    final jitter = ((index % 4) * 0.01);
    acid += jitter;
    sweet += ((index + 1) % 4) * 0.01;
    body += ((index + 2) % 4) * 0.01;
    balance += ((index + 3) % 4) * 0.01;

    return _ScoredRecipeEntry(
      recipe: recipe,
      acid: acid,
      sweet: sweet,
      body: body,
      balance: balance,
    );
  }

  static SmartBrewTemplateResult apply({
    required Map<String, dynamic> baseRecipe,
    required Map<String, dynamic>? bean,
    required SmartBrewTemplateProfile profile,
  }) {
    final beanInfo = _parseBeanProfile(bean);
    final baseDose = _readPositiveDouble(
      baseRecipe['coffeeWeightGrams'],
      fallback: 15.0,
    );
    final baseWater = _readPositiveDouble(
      baseRecipe['totalWaterWeightGrams'],
      fallback: (baseDose * 15.0),
    );
    final baseTemp = _readPositiveDouble(
      baseRecipe['waterTempCelsius'],
      fallback: 92.0,
    );
    final baseGrind = (baseRecipe['grindSize'] ?? 'Medium').toString().trim();
    final baseMethod = (baseRecipe['method'] ?? 'Hario V60').toString().trim();
    final baseTime = _readPositiveInt(
      baseRecipe['totalTimeSeconds'],
      fallback: 165,
    );

    if (profile == SmartBrewTemplateProfile.original ||
        profile == SmartBrewTemplateProfile.myRecipes) {
      final ratio = baseDose > 0 ? (baseWater / baseDose) : 15.0;
      final defaultMachine = _defaultMachineForMethod(
        method: baseMethod,
        beanInfo: beanInfo,
      );
      final tunedMap = Map<String, dynamic>.from(baseRecipe);
      tunedMap['smart_template_profile'] = profile.key;
      tunedMap['smart_recommended_machine'] = defaultMachine;
      tunedMap['smart_rationale'] = profile == SmartBrewTemplateProfile.myRecipes
          ? 'Resep custom racikan bar Anda siap diseduh langsung.'
          : 'Mengikuti parameter asli resep agar sesuai standar juara.';

      return SmartBrewTemplateResult(
        profile: profile,
        recommendedMachine: defaultMachine,
        recommendedGrind: baseGrind.isEmpty ? 'Medium' : baseGrind,
        tunedTempC: baseTemp,
        tunedDoseG: baseDose,
        tunedWaterMl: baseWater,
        tunedTotalSeconds: baseTime,
        ratioLabel: _formatRatio(ratio),
        beanContextSummary: beanInfo.summaryLabel,
        adaptationNote: profile == SmartBrewTemplateProfile.myRecipes
            ? 'Menggunakan resep bar buatan Anda untuk ${beanInfo.processLabel}.'
            : 'Resep standar dipertahankan utuh untuk karakter ${beanInfo.processLabel}.',
        tunedRecipe: tunedMap,
      );
    }

    final tuned = _computeTunedParameters(
      profile: profile,
      beanInfo: beanInfo,
      baseDose: baseDose,
      baseMethod: baseMethod,
    );

    final tunedMap = Map<String, dynamic>.from(baseRecipe);
    tunedMap['coffeeWeightGrams'] = _cleanNumber(baseDose);
    tunedMap['totalWaterWeightGrams'] = tuned.waterMl.round();
    tunedMap['waterTempCelsius'] = tuned.tempC.round();
    tunedMap['grindSize'] = tuned.grindLabel;
    tunedMap['method'] = tuned.methodLabel;
    tunedMap['totalTimeSeconds'] = tuned.totalSeconds;
    tunedMap['steps'] = tuned.steps;
    tunedMap['smart_template_profile'] = profile.key;
    tunedMap['smart_recommended_machine'] = tuned.machineLabel;
    tunedMap['smart_rationale'] = tuned.adaptationNote;

    return SmartBrewTemplateResult(
      profile: profile,
      recommendedMachine: tuned.machineLabel,
      recommendedGrind: tuned.grindLabel,
      tunedTempC: tuned.tempC,
      tunedDoseG: baseDose,
      tunedWaterMl: tuned.waterMl,
      tunedTotalSeconds: tuned.totalSeconds,
      ratioLabel: _formatRatio(tuned.waterMl / baseDose),
      beanContextSummary: beanInfo.summaryLabel,
      adaptationNote: tuned.adaptationNote,
      tunedRecipe: tunedMap,
    );
  }

  static _BeanCharacterization _parseBeanProfile(Map<String, dynamic>? bean) {
    final name = (bean?['name'] ?? 'Single Origin').toString().trim();
    final processRaw = (bean?['process'] ?? 'Washed').toString().trim();
    final roastRaw = (bean?['roast_level'] ?? 'Light-Medium').toString().trim();
    final notesRaw = bean?['tasting_notes'];
    final notesStr = notesRaw is List
        ? notesRaw.join(', ')
        : (notesRaw ?? '').toString();

    final combined = '$processRaw $roastRaw $notesStr'.toLowerCase();
    final isNatural =
        combined.contains('natural') ||
        combined.contains('anaerobic') ||
        combined.contains('carbonic') ||
        combined.contains('honey');
    final isWetHulled =
        combined.contains('wet-hulled') ||
        combined.contains('wet hulled') ||
        combined.contains('giling basah');
    final isDark = combined.contains('dark');
    final isLight =
        combined.contains('light') && !combined.contains('medium-dark');

    return _BeanCharacterization(
      name: name,
      processLabel: processRaw.isEmpty ? 'Washed' : processRaw,
      roastLabel: roastRaw.isEmpty ? 'Light-Medium' : roastRaw,
      isNaturalOrHoney: isNatural,
      isWetHulled: isWetHulled,
      isDark: isDark,
      isLight: isLight,
    );
  }

  static String _defaultMachineForMethod({
    required String method,
    required _BeanCharacterization beanInfo,
  }) {
    final lower = method.toLowerCase();
    if (lower.contains('espresso')) {
      return 'Mesin Espresso 9 Bar (PID ${beanInfo.isLight ? '93°C' : '90°C'})';
    }
    if (lower.contains('aeropress')) {
      return 'AeroPress + Paper Filter';
    }
    if (lower.contains('kalita')) {
      return 'Kalita Wave 185 (Flat-Bottom)';
    }
    if (lower.contains('switch')) {
      return 'Hario Switch (Hybrid Immersion)';
    }
    return 'Hario V60 / Conical Pour-Over';
  }

  static _TunedProfileOutput _computeTunedParameters({
    required SmartBrewTemplateProfile profile,
    required _BeanCharacterization beanInfo,
    required double baseDose,
    required String baseMethod,
  }) {
    final isEspresso = baseMethod.toLowerCase().contains('espresso');
    final ratio = switch (profile) {
      SmartBrewTemplateProfile.brightAcid => isEspresso ? 2.5 : 15.5,
      SmartBrewTemplateProfile.sweet => isEspresso ? 2.1 : 15.0,
      SmartBrewTemplateProfile.heavyBody => isEspresso ? 1.8 : 13.5,
      SmartBrewTemplateProfile.balanced => isEspresso ? 2.0 : 15.5,
      SmartBrewTemplateProfile.original ||
      SmartBrewTemplateProfile.myRecipes =>
        15.0,
    };
    final waterMl = (baseDose * ratio).roundToDouble();

    final double tempC = switch (profile) {
      SmartBrewTemplateProfile.brightAcid => beanInfo.isDark
          ? 89.0
          : (beanInfo.isNaturalOrHoney ? 92.0 : (beanInfo.isLight ? 95.0 : 93.0)),
      SmartBrewTemplateProfile.sweet => beanInfo.isDark
          ? 87.0
          : (beanInfo.isNaturalOrHoney ? 89.0 : (beanInfo.isLight ? 92.0 : 90.0)),
      SmartBrewTemplateProfile.heavyBody => beanInfo.isDark
          ? 86.0
          : (beanInfo.isWetHulled ? 88.0 : (beanInfo.isLight ? 91.0 : 89.0)),
      SmartBrewTemplateProfile.balanced => beanInfo.isDark
          ? 88.0
          : (beanInfo.isNaturalOrHoney ? 90.0 : (beanInfo.isLight ? 92.0 : 90.5)),
      SmartBrewTemplateProfile.original ||
      SmartBrewTemplateProfile.myRecipes =>
        92.0,
    };

    final String grindLabel = switch (profile) {
      SmartBrewTemplateProfile.brightAcid =>
        isEspresso ? 'Espresso Fine-Medium' : 'Medium-Coarse',
      SmartBrewTemplateProfile.sweet => isEspresso ? 'Espresso Fine' : 'Medium',
      SmartBrewTemplateProfile.heavyBody =>
        isEspresso ? 'Espresso Extra-Fine' : 'Medium-Fine',
      SmartBrewTemplateProfile.balanced =>
        isEspresso ? 'Espresso Fine' : 'Medium',
      SmartBrewTemplateProfile.original ||
      SmartBrewTemplateProfile.myRecipes =>
        'Medium',
    };

    final String machineLabel = switch (profile) {
      SmartBrewTemplateProfile.brightAcid => isEspresso
          ? 'Mesin Espresso 9 Bar / Lever Turbo Shot'
          : (beanInfo.isDark || beanInfo.isWetHulled
              ? 'Kalita Wave 185 / V60 High-Flow'
              : 'Conical Ceramic Dripper (Hario V60 / Origami)'),
      SmartBrewTemplateProfile.sweet => isEspresso
          ? 'Mesin Espresso 8–9 Bar (Pre-Infusion Lembut)'
          : (beanInfo.isLight
              ? 'Hario V60 02 / Hario Switch (Slow Pour)'
              : 'Hario V60 Plastic / Kalita Wave 185'),
      SmartBrewTemplateProfile.heavyBody => isEspresso
          ? 'Mesin Espresso 9 Bar (Ristretto 1:1.8)'
          : (beanInfo.isWetHulled || beanInfo.isDark
              ? 'Hario Switch Immersion / French Press'
              : 'AeroPress Metal Filter / Hario Switch'),
      SmartBrewTemplateProfile.balanced => isEspresso
          ? 'Mesin Espresso 9 Bar Stabil PID'
          : 'Kalita Wave 185 / Hario V60 02',
      SmartBrewTemplateProfile.original ||
      SmartBrewTemplateProfile.myRecipes =>
        baseMethod,
    };

    final String methodLabel = switch (profile) {
      SmartBrewTemplateProfile.brightAcid =>
        isEspresso ? 'Espresso Turbo Bright' : 'Hario V60',
      SmartBrewTemplateProfile.sweet =>
        isEspresso ? 'Espresso Sweet Shot' : 'Hario V60 02',
      SmartBrewTemplateProfile.heavyBody =>
        isEspresso ? 'Espresso Ristretto' : 'Hario Switch / AeroPress',
      SmartBrewTemplateProfile.balanced =>
        isEspresso ? 'Espresso Balance' : 'Kalita Wave / V60',
      SmartBrewTemplateProfile.original ||
      SmartBrewTemplateProfile.myRecipes =>
        baseMethod,
    };

    final steps = _buildSmartSteps(profile: profile, waterMl: waterMl);
    final totalSeconds = steps.fold<int>(
      0,
      (sum, step) => sum + ((step['durationSeconds'] as num?)?.toInt() ?? 35),
    );

    final String note = switch (profile) {
      SmartBrewTemplateProfile.brightAcid =>
        'Karakter ${beanInfo.processLabel} (${beanInfo.roastLabel}): fase awal 50% + gilingan ${grindLabel.toLowerCase()} angkat acidity cerah tanpa getir.',
      SmartBrewTemplateProfile.sweet =>
        'Karakter ${beanInfo.processLabel} (${beanInfo.roastLabel}): bloom kecil & suhu ${tempC.round()}°C kunci rasa manis karamel & buah matang.',
      SmartBrewTemplateProfile.heavyBody =>
        'Karakter ${beanInfo.processLabel} (${beanInfo.roastLabel}): rasio pekat 1:${ratio.toStringAsFixed(1)} & 5 fase perlahan hasilkan tekstur syrupy.',
      SmartBrewTemplateProfile.balanced =>
        'Karakter ${beanInfo.processLabel} (${beanInfo.roastLabel}): 4 tuangan rata di ${tempC.round()}°C seimbangkan keasaman, manis & body.',
      SmartBrewTemplateProfile.original ||
      SmartBrewTemplateProfile.myRecipes =>
        '',
    };

    return _TunedProfileOutput(
      waterMl: waterMl,
      tempC: tempC,
      grindLabel: grindLabel,
      machineLabel: machineLabel,
      methodLabel: methodLabel,
      totalSeconds: totalSeconds,
      steps: steps,
      adaptationNote: note,
    );
  }

  static List<Map<String, dynamic>> _buildSmartSteps({
    required SmartBrewTemplateProfile profile,
    required double waterMl,
  }) {
    final total = waterMl.round();
    switch (profile) {
      case SmartBrewTemplateProfile.brightAcid:
        final bloom = (total * 0.27).round();
        final p2 = (total * 0.23).round();
        final p3 = (total * 0.25).round();
        final p4 = (total - bloom - p2 - p3).clamp(10, total);
        return [
          {
            'title': 'Bloom Cepat & Swirl ${bloom}ml',
            'durationSeconds': 35,
            'waterAddedGrams': bloom,
          },
          {
            'title': 'Tuangan Acid 4:6 Fase Awal ${p2}ml',
            'durationSeconds': 30,
            'waterAddedGrams': p2,
          },
          {
            'title': 'Aliran Cerah Clarity ${p3}ml',
            'durationSeconds': 35,
            'waterAddedGrams': p3,
          },
          {
            'title': 'Bilas Akhir Clean Finish ${p4}ml',
            'durationSeconds': 40,
            'waterAddedGrams': p4,
          },
        ];
      case SmartBrewTemplateProfile.sweet:
        final bloom = (total * 0.18).round();
        final p2 = (total * 0.32).round();
        final p3 = (total * 0.26).round();
        final p4 = (total - bloom - p2 - p3).clamp(10, total);
        return [
          {
            'title': 'Bloom Lembut Rendah ${bloom}ml',
            'durationSeconds': 40,
            'waterAddedGrams': bloom,
          },
          {
            'title': 'Tuangan Kunci Manis ${p2}ml',
            'durationSeconds': 40,
            'waterAddedGrams': p2,
          },
          {
            'title': 'Pusaran Tengah Halus ${p3}ml',
            'durationSeconds': 45,
            'waterAddedGrams': p3,
          },
          {
            'title': 'Sweet Tail Finish ${p4}ml',
            'durationSeconds': 45,
            'waterAddedGrams': p4,
          },
        ];
      case SmartBrewTemplateProfile.heavyBody:
        final bloom = (total * 0.20).round();
        final p2 = (total * 0.20).round();
        final p3 = (total * 0.20).round();
        final p4 = (total * 0.20).round();
        final p5 = (total - bloom - p2 - p3 - p4).clamp(10, total);
        return [
          {
            'title': 'Bloom Intensif + Aduk ${bloom}ml',
            'durationSeconds': 45,
            'waterAddedGrams': bloom,
          },
          {
            'title': 'Ekstraksi Body Phase 1 (${p2}ml)',
            'durationSeconds': 35,
            'waterAddedGrams': p2,
          },
          {
            'title': 'Ekstraksi Body Phase 2 (${p3}ml)',
            'durationSeconds': 35,
            'waterAddedGrams': p3,
          },
          {
            'title': 'Infusi Tekstur Sirup (${p4}ml)',
            'durationSeconds': 40,
            'waterAddedGrams': p4,
          },
          {
            'title': 'Drawdown Pekat Akhir (${p5}ml)',
            'durationSeconds': 40,
            'waterAddedGrams': p5,
          },
        ];
      case SmartBrewTemplateProfile.balanced:
      case SmartBrewTemplateProfile.original:
      case SmartBrewTemplateProfile.myRecipes:
        final bloom = (total * 0.22).round();
        final p2 = (total * 0.28).round();
        final p3 = (total * 0.25).round();
        final p4 = (total - bloom - p2 - p3).clamp(10, total);
        return [
          {
            'title': 'Bloom Seimbang ${bloom}ml',
            'durationSeconds': 40,
            'waterAddedGrams': bloom,
          },
          {
            'title': 'Tuangan Awal Merata ${p2}ml',
            'durationSeconds': 40,
            'waterAddedGrams': p2,
          },
          {
            'title': 'Ekstraksi Tengah Harmoni ${p3}ml',
            'durationSeconds': 40,
            'waterAddedGrams': p3,
          },
          {
            'title': 'Penutup Clean Balance ${p4}ml',
            'durationSeconds': 45,
            'waterAddedGrams': p4,
          },
        ];
    }
  }

  static double _readPositiveDouble(dynamic raw, {required double fallback}) {
    if (raw is num && raw > 0) return raw.toDouble();
    final parsed = double.tryParse((raw ?? '').toString());
    if (parsed != null && parsed > 0) return parsed;
    return fallback;
  }

  static int _readPositiveInt(dynamic raw, {required int fallback}) {
    if (raw is num && raw > 0) return raw.toInt();
    final parsed = int.tryParse((raw ?? '').toString());
    if (parsed != null && parsed > 0) return parsed;
    return fallback;
  }

  static num _cleanNumber(double v) => v == v.roundToDouble() ? v.round() : v;

  static String _formatRatio(double ratio) {
    final clean = (ratio * 10).round() / 10;
    return clean == clean.roundToDouble()
        ? '1:${clean.round()}'
        : '1:${clean.toStringAsFixed(1)}';
  }
}

class _ScoredRecipeEntry {
  final Map<String, dynamic> recipe;
  final double acid;
  final double sweet;
  final double body;
  final double balance;

  const _ScoredRecipeEntry({
    required this.recipe,
    required this.acid,
    required this.sweet,
    required this.body,
    required this.balance,
  });

  double scoreFor(SmartBrewTemplateProfile profile) => switch (profile) {
        SmartBrewTemplateProfile.brightAcid => acid,
        SmartBrewTemplateProfile.sweet => sweet,
        SmartBrewTemplateProfile.heavyBody => body,
        SmartBrewTemplateProfile.balanced => balance,
        SmartBrewTemplateProfile.original ||
        SmartBrewTemplateProfile.myRecipes =>
          balance,
      };

  SmartBrewTemplateProfile get dominantProfile {
    final entries = [
      MapEntry(SmartBrewTemplateProfile.brightAcid, acid),
      MapEntry(SmartBrewTemplateProfile.sweet, sweet),
      MapEntry(SmartBrewTemplateProfile.heavyBody, body),
      MapEntry(SmartBrewTemplateProfile.balanced, balance),
    ];
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.first.key;
  }

  double marginFor(SmartBrewTemplateProfile profile) {
    final target = scoreFor(profile);
    final others = [
      if (profile != SmartBrewTemplateProfile.brightAcid) acid,
      if (profile != SmartBrewTemplateProfile.sweet) sweet,
      if (profile != SmartBrewTemplateProfile.heavyBody) body,
      if (profile != SmartBrewTemplateProfile.balanced) balance,
    ];
    final maxOther = others.isEmpty ? 0.0 : others.reduce(math.max);
    return target - (maxOther * 0.35);
  }
}

class _BeanCharacterization {
  final String name;
  final String processLabel;
  final String roastLabel;
  final bool isNaturalOrHoney;
  final bool isWetHulled;
  final bool isDark;
  final bool isLight;

  const _BeanCharacterization({
    required this.name,
    required this.processLabel,
    required this.roastLabel,
    required this.isNaturalOrHoney,
    required this.isWetHulled,
    required this.isDark,
    required this.isLight,
  });

  String get summaryLabel => '$name • $processLabel · $roastLabel';
}

class _TunedProfileOutput {
  final double waterMl;
  final double tempC;
  final String grindLabel;
  final String machineLabel;
  final String methodLabel;
  final int totalSeconds;
  final List<Map<String, dynamic>> steps;
  final String adaptationNote;

  const _TunedProfileOutput({
    required this.waterMl,
    required this.tempC,
    required this.grindLabel,
    required this.machineLabel,
    required this.methodLabel,
    required this.totalSeconds,
    required this.steps,
    required this.adaptationNote,
  });
}
