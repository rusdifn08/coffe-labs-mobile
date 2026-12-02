import 'dart:math' as math;

import '../../domain/voice_recipe_models.dart';
import '../../../../services/api_service.dart';

/// Menganalisis seluruh katalog resep (global + custom) secara deterministik untuk
/// pencarian perintah suara, profiling sensori (asam/manis/body/clean), & pemetaan biji.
class RecipeCatalogAnalyzerService {
  const RecipeCatalogAnalyzerService();

  static RecipeSensoryProfile profileRecipe(Map<String, dynamic> recipe) {
    final title = (recipe['title'] ?? '').toString();
    final bean = (recipe['beanName'] ?? '').toString();
    final notes = (recipe['tastingNotes'] ?? '').toString();
    final desc = (recipe['description'] ?? '').toString();
    final method = (recipe['method'] ?? recipe['category'] ?? 'V60').toString();
    final text = '$title $bean $notes $desc $method'.toLowerCase();

    final dose = ((recipe['coffeeWeightGrams'] as num?)?.toDouble() ?? 15.0)
        .clamp(1.0, 300.0);
    final water =
        ((recipe['totalWaterWeightGrams'] as num?)?.toDouble() ?? 225.0)
            .clamp(10.0, 3000.0);
    final ice = ((recipe['iceWeightGrams'] as num?)?.toDouble() ?? 0.0)
        .clamp(0.0, 1500.0);
    final temp =
        ((recipe['waterTempCelsius'] as num?)?.toInt() ?? 92).clamp(4, 100);
    final totalSec =
        ((recipe['totalTimeSeconds'] as num?)?.toInt() ?? 150).clamp(15, 86400);
    final ratio = (water + ice) / dose;
    final isIced =
        ice > 0 || text.contains('iced') || text.contains('cold brew') || temp <= 25;

    var acidity = 45;
    var sweetness = 50;
    var body = 45;
    var clarity = 55;
    var bitterness = 30;

    if (text.contains('washed') ||
        text.contains('ethiopia') ||
        text.contains('kenya') ||
        text.contains('kintamani') ||
        text.contains('citrus') ||
        text.contains('lemon') ||
        text.contains('orange') ||
        text.contains('bergamot') ||
        text.contains('asam') ||
        text.contains('bright') ||
        text.contains('berry') ||
        text.contains('geisha') ||
        text.contains('gesha')) {
      acidity += 34;
      clarity += 18;
    }
    if (temp >= 92 && !text.contains('espresso')) acidity += 8;
    if (ratio >= 15.5) clarity += 16;

    if (text.contains('wine') ||
        text.contains('natural') ||
        text.contains('anaerobic') ||
        text.contains('honey') ||
        text.contains('caramel') ||
        text.contains('manis') ||
        text.contains('sweet') ||
        text.contains('peach') ||
        text.contains('strawberry') ||
        text.contains('brown sugar')) {
      sweetness += 34;
    }

    if (text.contains('espresso') ||
        text.contains('moka') ||
        text.contains('french press') ||
        text.contains('robusta') ||
        text.contains('sumatra') ||
        text.contains('mandailing') ||
        text.contains('toraja') ||
        text.contains('chocolate') ||
        text.contains('dark') ||
        text.contains('creamy') ||
        text.contains('bold') ||
        text.contains('body')) {
      body += 36;
      bitterness += 24;
      clarity -= 16;
    }
    if (ratio <= 13.0) {
      body += 16;
      bitterness += 12;
    }
    if (text.contains('jasmine') ||
        text.contains('floral') ||
        text.contains('tea') ||
        text.contains('chamomile') ||
        text.contains('v60') ||
        text.contains('chemex') ||
        text.contains('origami')) {
      clarity += 14;
    }

    acidity = acidity.clamp(10, 99);
    sweetness = sweetness.clamp(10, 99);
    body = body.clamp(10, 99);
    clarity = clarity.clamp(10, 99);
    bitterness = bitterness.clamp(10, 99);

    final traitScores = <String, int>{
      'Dominan Asam Segar': acidity,
      'Manis & Berlapis': sweetness,
      'Body Tebal & Bold': body,
      'Clean & Floral': clarity,
    };
    final dominant = traitScores.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;

    return RecipeSensoryProfile(
      acidityScore: acidity,
      sweetnessScore: sweetness,
      bodyScore: body,
      clarityScore: clarity,
      bitternessScore: bitterness,
      dominantTrait: dominant,
      beanLabel: bean.isEmpty ? 'Single Origin' : bean,
      methodLabel: method,
      isIced: isIced,
      brewRatio: double.parse(ratio.toStringAsFixed(1)),
      totalSeconds: totalSec,
    );
  }

  static VoiceSearchIntent parseLocalIntent(String transcript) {
    final clean = transcript.trim();
    final low = clean.toLowerCase();

    String? dom;
    if (low.contains('asam') ||
        low.contains('acidity') ||
        low.contains('citrus') ||
        low.contains('segar') ||
        low.contains('kecut')) {
      dom = 'ASAM';
    } else if (low.contains('manis') ||
        low.contains('sweet') ||
        low.contains('karamel') ||
        low.contains('madu')) {
      dom = 'MANIS';
    } else if (low.contains('tebal') ||
        low.contains('body') ||
        low.contains('pahit') ||
        low.contains('bold') ||
        low.contains('coklat') ||
        low.contains('creamy')) {
      dom = 'BODY_TEBAL';
    } else if (low.contains('floral') ||
        low.contains('teh') ||
        low.contains('tea') ||
        low.contains('clean') ||
        low.contains('ringan')) {
      dom = 'CLEAN_FLORAL';
    }

    const beans = [
      'gayo wine',
      'gayo',
      'aceh',
      'malabar',
      'kintamani',
      'bali',
      'toraja',
      'flores',
      'kerinci',
      'ethiopia',
      'kenya',
      'geisha',
      'gesha',
      'panama',
      'colombia',
      'brazil',
      'mandailing',
      'wamena',
    ];
    final beanKw = beans.where(low.contains).toList();

    const procs = ['wine', 'natural', 'anaerobic', 'washed', 'honey', 'wet hulled'];
    final procKw = procs.where(low.contains).toList();

    const methods = [
      'v60',
      'kalita',
      'aeropress',
      'origami',
      'chemex',
      'espresso',
      'cold brew',
      'japanese',
      'moka',
      'french press',
      'vietnam',
      'syphon',
      'switch',
    ];
    final methodKw = methods.where(low.contains).toList();

    String? tempPref;
    if (low.contains('dingin') ||
        low.contains('es ') ||
        low.contains('iced') ||
        low.contains('cold')) {
      tempPref = 'ICED';
    } else if (low.contains('panas') || low.contains('hot')) {
      tempPref = 'HOT';
    }

    return VoiceSearchIntent(
      cleanedTranscript: clean,
      dominantFlavor: dom,
      beanKeywords: beanKw,
      processKeywords: procKw,
      methodKeywords: methodKw,
      tempPreference: tempPref,
      summaryId: 'Analisis perintah: "$clean"',
    );
  }

  static RecipeCatalogAnalyticsSummary analyzeAndMatch({
    required List<dynamic> rawRecipes,
    required String transcript,
    VoiceSearchIntent? serverIntent,
  }) {
    final intent = serverIntent ?? parseLocalIntent(transcript);
    final sanitized = rawRecipes
        .whereType<Map>()
        .map((m) => ApiService.sanitizeRecipe(m))
        .toList();

    var highAcid = 0;
    var highSweet = 0;
    var heavyBody = 0;
    var cleanFloral = 0;
    double ratioSum = 0;
    double tempSum = 0;
    int durSum = 0;
    final beanCounts = <String, int>{};
    final methodCounts = <String, int>{};
    final scored = <VoiceAnalyzedRecipeMatch>[];

    final stopWords = <String>{
      'cari',
      'carikan',
      'resep',
      'kopi',
      'yang',
      'dominan',
      'pake',
      'pakai',
      'dari',
      'dengan',
      'untuk',
      'analisis',
      'analisa',
      'semua',
      'dong',
      'tolong',
      'rasa',
      'buat',
      'mana',
    };
    final tokens = transcript
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 3 && !stopWords.contains(t))
        .toList();

    for (final r in sanitized) {
      final prof = profileRecipe(r);
      if (prof.acidityScore >= 72) highAcid++;
      if (prof.sweetnessScore >= 72) highSweet++;
      if (prof.bodyScore >= 72) heavyBody++;
      if (prof.clarityScore >= 72) cleanFloral++;
      ratioSum += prof.brewRatio;
      tempSum += ((r['waterTempCelsius'] as num?)?.toDouble() ?? 92.0);
      durSum += prof.totalSeconds;

      final shortBean = prof.beanLabel.split('(').first.trim();
      if (shortBean.isNotEmpty) {
        beanCounts[shortBean] = (beanCounts[shortBean] ?? 0) + 1;
      }
      if (prof.methodLabel.isNotEmpty) {
        methodCounts[prof.methodLabel] =
            (methodCounts[prof.methodLabel] ?? 0) + 1;
      }

      // Score match against intent
      double score = 0;
      final reasons = <String>[];
      final fullHaystack =
          '${r['title']} ${r['beanName']} ${r['tastingNotes']} ${r['method']} ${r['category']} ${r['description']}'
              .toLowerCase();

      switch (intent.dominantFlavor) {
        case 'ASAM':
          if (prof.acidityScore >= 68) {
            score += (prof.acidityScore - 40) * 1.1;
            reasons.add('Acidity tinggi (${prof.acidityScore}%)');
          } else {
            score -= 12;
          }
          break;
        case 'MANIS':
          if (prof.sweetnessScore >= 68) {
            score += (prof.sweetnessScore - 40) * 1.1;
            reasons.add('Manis dominan (${prof.sweetnessScore}%)');
          } else {
            score -= 10;
          }
          break;
        case 'BODY_TEBAL':
          if (prof.bodyScore >= 68) {
            score += (prof.bodyScore - 40) * 1.1;
            reasons.add('Body tebal (${prof.bodyScore}%)');
          } else {
            score -= 10;
          }
          break;
        case 'CLEAN_FLORAL':
          if (prof.clarityScore >= 70) {
            score += (prof.clarityScore - 40) * 1.1;
            reasons.add('Clean & Floral (${prof.clarityScore}%)');
          } else {
            score -= 8;
          }
          break;
      }

      for (final b in intent.beanKeywords) {
        if (fullHaystack.contains(b)) {
          score += 36;
          reasons.add('Pakai biji ${_titleCase(b)}');
        }
      }
      for (final p in intent.processKeywords) {
        if (fullHaystack.contains(p)) {
          score += 24;
          reasons.add('Proses ${_titleCase(p)}');
        }
      }
      for (final m in intent.methodKeywords) {
        if (fullHaystack.contains(m)) {
          score += 28;
          reasons.add('Metode ${prof.methodLabel}');
        }
      }
      if (intent.tempPreference == 'ICED') {
        score += prof.isIced ? 22 : -18;
        if (prof.isIced) reasons.add('Sajian Dingin / Es');
      } else if (intent.tempPreference == 'HOT') {
        score += !prof.isIced ? 14 : -15;
      }

      for (final tk in tokens) {
        if (fullHaystack.contains(tk)) {
          score += 14;
        }
      }

      final hasSpecificFilter = intent.dominantFlavor != null ||
          intent.beanKeywords.isNotEmpty ||
          intent.processKeywords.isNotEmpty ||
          intent.methodKeywords.isNotEmpty ||
          tokens.isNotEmpty;

      if (!hasSpecificFilter) {
        score = math.max(
          55,
          ((prof.acidityScore + prof.sweetnessScore + prof.clarityScore) / 3.0),
        );
        reasons.add(prof.dominantTrait);
      }

      if (score >= 18) {
        final pct = score.clamp(35, 99).round();
        if (reasons.isEmpty) reasons.add(prof.dominantTrait);
        scored.add(
          VoiceAnalyzedRecipeMatch(
            recipe: r,
            scorePercent: pct,
            reasons: reasons.take(3).toList(),
            profile: prof,
          ),
        );
      }
    }

    scored.sort((a, b) => b.scorePercent.compareTo(a.scorePercent));
    final count = sanitized.isEmpty ? 1 : sanitized.length;
    final topBeans = beanCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topMethods = methodCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return RecipeCatalogAnalyticsSummary(
      totalAnalyzed: sanitized.length,
      matchedCount: scored.length,
      highAcidityCount: highAcid,
      highSweetnessCount: highSweet,
      heavyBodyCount: heavyBody,
      cleanFloralCount: cleanFloral,
      topBeans: topBeans.take(5).toList(),
      topMethods: topMethods.take(5).toList(),
      avgRatio: double.parse((ratioSum / count).toStringAsFixed(1)),
      avgTempC: double.parse((tempSum / count).toStringAsFixed(1)),
      avgDurationSec: (durSum / count).round(),
      insightHeadline: intent.summaryId,
      matches: scored.take(25).toList(),
    );
  }

  static String _titleCase(String s) => s
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}
