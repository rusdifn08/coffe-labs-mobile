import 'package:flutter/material.dart';

/// Authoring architecture styles determining how recipe parameters, ingredients,
/// and step-by-step instructions behave for each brewing method.
enum EditorBrewStyle {
  pourOver,
  japaneseIced,
  espresso,
  coldBrew,
  syphon,
  mokaPot,
  turkish,
  aeropress,
  frenchPress,
  clever,
  vietnamPhin,
  cupping,
}

class RecipeStepDraft {
  final TextEditingController titleCtrl;
  final TextEditingController durationCtrl;
  final TextEditingController waterCtrl;
  final TextEditingController instructionCtrl;

  /// Semantic phase identifier (`bloom`, `pour`, `prep`, `preinfusion`,
  /// `extraction`, `steam_milk`, `assemble`, `cold_steep`, `filter`,
  /// `heat`, `vacuum_drawdown`, `immersion_steep`, `press`, `break_crust`).
  String phaseType;

  /// True for long-horizon maceration steps (Cold Brew / Drip in hours).
  bool durationInHours;

  /// True when loaded from a custom existing recipe or edited directly by user.
  /// When false, [syncSmartInstruction] keeps description synchronized with water & duration.
  bool isInstructionCustomized;

  RecipeStepDraft({
    String title = '',
    String duration = '35',
    String water = '50',
    String instruction = '',
    this.phaseType = 'pour',
    this.durationInHours = false,
    this.isInstructionCustomized = false,
  })  : titleCtrl = TextEditingController(text: title),
        durationCtrl = TextEditingController(text: duration),
        waterCtrl = TextEditingController(text: water),
        instructionCtrl = TextEditingController(text: instruction);

  int get effectiveDurationSeconds {
    final parsed = int.tryParse(durationCtrl.text.trim()) ??
        (durationInHours ? 16 : 30);
    if (durationInHours) {
      return (parsed.clamp(1, 72)) * 3600;
    }
    return parsed.clamp(1, 3600);
  }

  static String buildSmartInstruction({
    required String title,
    required int waterMl,
    required int durationSec,
    required int cumulativeWaterMl,
    required int stepIndex,
    bool isLastStep = false,
    EditorBrewStyle style = EditorBrewStyle.pourOver,
    double coffeeDoseG = 15.0,
    double waterTempC = 92.0,
    String phaseType = 'pour',
    bool durationInHours = false,
  }) {
    final lowerTitle = title.toLowerCase();
    final doseStr = coffeeDoseG % 1 == 0
        ? coffeeDoseG.toInt().toString()
        : coffeeDoseG.toStringAsFixed(1);
    final tempStr = waterTempC.round().toString();

    switch (style) {
      case EditorBrewStyle.espresso:
        if (phaseType == 'prep' ||
            lowerTitle.contains('dose') ||
            lowerTitle.contains('wdt') ||
            lowerTitle.contains('tamp') ||
            lowerTitle.contains('puck')) {
          return 'Giling $doseStr g kopi halus ke portafilter basket, ratakan dengan jarum WDT, lalu tamp datar presisi selama $durationSec detik.';
        }
        if (phaseType == 'preinfusion' ||
            lowerTitle.contains('pre-infus') ||
            lowerTitle.contains('infusi')) {
          return 'Lakukan pre-infusion tekanan rendah 2–3 bar pada suhu $tempStr°C selama $durationSec detik agar coffee puck basah merata sebelum 9-bar.';
        }
        if (phaseType == 'extraction' ||
            lowerTitle.contains('ekstraksi') ||
            lowerTitle.contains('shot') ||
            lowerTitle.contains('yield')) {
          final targetYield = waterMl > 0 ? waterMl : (coffeeDoseG * 2).round();
          return 'Ekstraksi 9-bar penuh selama $durationSec detik hingga mendapatkan target yield $targetYield g espresso dengan crema hazelnut mengkilap.';
        }
        if (phaseType == 'steam_milk' ||
            lowerTitle.contains('steam') ||
            lowerTitle.contains('susu') ||
            lowerTitle.contains('milk')) {
          final milkMl = waterMl > 0 ? waterMl : 150;
          return 'Steam $milkMl ml susu dingin ($tempStr°C -> microfoam 60–65°C glossy) selama $durationSec detik lalu tuang membentuk microfoam halus.';
        }
        if (phaseType == 'assemble' ||
            lowerTitle.contains('racik') ||
            lowerTitle.contains('tuang') ||
            lowerTitle.contains('es') ||
            lowerTitle.contains('campur')) {
          final mixerMl = waterMl > 0 ? waterMl : 120;
          return 'Campurkan espresso shot dengan $mixerMl ml bahan pelengkap / es ke gelas saji dalam $durationSec detik lalu aduk atau sajikan berlapis.';
        }
        return 'Jalankan tahap barista "$title" ($doseStr g kopi) selama $durationSec detik dengan kontrol tekanan & waktu presisi.';

      case EditorBrewStyle.coldBrew:
        if (durationInHours ||
            phaseType == 'cold_steep' ||
            lowerTitle.contains('rendam') ||
            lowerTitle.contains('steep') ||
            lowerTitle.contains('alarm')) {
          final hrs = durationSec.clamp(1, 72);
          return 'Simpan rendaman $doseStr g kopi & air $cumulativeWaterMl ml di suhu $tempStr°C selama $hrs jam hingga alarm selesai berbunyi.';
        }
        if (phaseType == 'filter' ||
            lowerTitle.contains('saring') ||
            lowerTitle.contains('botol')) {
          return 'Saring konsentrat Cold Brew perlahan dengan filter kertas/kain halus selama $durationSec detik ke botol kaca bersih agar bebas ampas.';
        }
        final ml = waterMl > 0 ? waterMl : cumulativeWaterMl;
        return 'Masukkan $doseStr g kopi gilingan kasar+, tuang $ml ml air dingin $tempStr°C lalu aduk merata selama $durationSec detik agar terhidrasi sempurna.';

      case EditorBrewStyle.syphon:
        if (phaseType == 'heat' ||
            lowerTitle.contains('panas') ||
            lowerTitle.contains('naik') ||
            lowerTitle.contains('bawah')) {
          final ml = waterMl > 0 ? waterMl : cumulativeWaterMl;
          return 'Isi bejana kaca bawah $ml ml air lalu panaskan hingga tekanan uap menaikkan seluruh air ke corong atas dalam $durationSec detik.';
        }
        if (phaseType == 'vacuum_drawdown' ||
            lowerTitle.contains('turun') ||
            lowerTitle.contains('vakum') ||
            lowerTitle.contains('dome')) {
          return 'Matikan pemanas setelah total air $cumulativeWaterMl ml kontak penuh; dinginkan dasar bejana agar vakum menarik kopi turun dalam $durationSec detik.';
        }
        return 'Masukkan $doseStr g kopi ke bejana atas ($tempStr°C), lakukan cross-stir dengan spatula bambu selama $durationSec detik untuk ekstraksi merata.';

      case EditorBrewStyle.mokaPot:
        if (phaseType == 'heat' ||
            lowerTitle.contains('boiler') ||
            lowerTitle.contains('isi')) {
          final ml = waterMl > 0 ? waterMl : cumulativeWaterMl;
          return 'Isi boiler bawah $ml ml air hangat ($tempStr°C) di bawah katup safety, pasang corong berisi $doseStr g kopi tanpa ditekan ($durationSec detik).';
        }
        if (phaseType == 'extraction' ||
            lowerTitle.contains('api') ||
            lowerTitle.contains('alir') ||
            lowerTitle.contains('madu')) {
          return 'Panaskan dengan api kecil–sedang dengan tutup terbuka selama $durationSec detik hingga aliran kopi keemasan mengalir mulus ke atas.';
        }
        return 'Angkat Moka Pot tepat sebelum terdengar bunyi desis sputtering dan dinginkan dasar teko di bawah air mengalir ($durationSec detik) agar bebas rasa pahit.';

      case EditorBrewStyle.turkish:
        if (phaseType == 'prep' ||
            lowerTitle.contains('campur') ||
            lowerTitle.contains('aduk')) {
          final ml = waterMl > 0 ? waterMl : cumulativeWaterMl;
          return 'Campur $doseStr g kopi bubuk ekstra halus dengan $ml ml air suhu ruang di cezve, aduk satu kali hingga larut dalam $durationSec detik lalu nyalakan api kecil.';
        }
        if (phaseType == 'heat' || lowerTitle.contains('busa')) {
          return 'Panaskan sangat perlahan di api lilin selama $durationSec detik tanpa diaduk lagi agar lapisan foam köpük tebal terbentuk di permukaan.';
        }
        return 'Saat busa emas naik ke leher cezve, langsung angkat sebelum mendidih dalam $durationSec detik dan tuang perlahan ke cangkir demitasse.';

      case EditorBrewStyle.frenchPress:
        if (phaseType == 'press' ||
            lowerTitle.contains('crust') ||
            lowerTitle.contains('plunger') ||
            lowerTitle.contains('tekan')) {
          return 'Pecahkan kerak kopi atas dengan sendok lalu tekan plunger perlahan hingga batas ampas dalam $durationSec detik sebelum dituang.';
        }
        if (phaseType == 'immersion_steep' ||
            lowerTitle.contains('steep') ||
            lowerTitle.contains('rendam')) {
          return 'Biarkan terendam penuh tanpa gangguan pada suhu $tempStr°C selama $durationSec detik agar body kaya & sedimen turun.';
        }
        final ml = waterMl > 0 ? waterMl : cumulativeWaterMl;
        return 'Tuang seluruh $ml ml air panas ($tempStr°C) merata ke atas $doseStr g kopi gilingan kasar dalam $durationSec detik lalu tutup carafe.';

      case EditorBrewStyle.aeropress:
        if (phaseType == 'press' ||
            lowerTitle.contains('press') ||
            lowerTitle.contains('tekan')) {
          return 'Keluarkan udara berlebih, balik/pasang di atas server lalu tekan plunger stabil dan lembut selama $durationSec detik hingga berdesis.';
        }
        if (phaseType == 'immersion_steep' ||
            lowerTitle.contains('steep') ||
            lowerTitle.contains('rendam')) {
          return 'Diamkan fase perendaman AeroPress ($doseStr g kopi / $cumulativeWaterMl ml air) selama $durationSec detik agar rasa manis & seimbang.';
        }
        final ml = waterMl > 0 ? waterMl : cumulativeWaterMl;
        return 'Tuang $ml ml air panas ($tempStr°C) ke chamber berisi $doseStr g kopi lalu aduk perlahan 3x bolak-balik selama $durationSec detik.';

      case EditorBrewStyle.clever:
        if (phaseType == 'press' ||
            lowerTitle.contains('buka') ||
            lowerTitle.contains('release') ||
            lowerTitle.contains('valve')) {
          return 'Buka klep / letakkan Clever Dripper di atas server agar $cumulativeWaterMl ml kopi turun bersih dan manis selama $durationSec detik.';
        }
        if (phaseType == 'immersion_steep' ||
            lowerTitle.contains('steep') ||
            lowerTitle.contains('rendam')) {
          return 'Tutup klep & rendam $doseStr g kopi dengan $cumulativeWaterMl ml air ($tempStr°C) selama $durationSec detik, lalu swirl ringan sekali.';
        }
        final ml = waterMl > 0 ? waterMl : cumulativeWaterMl;
        return 'Dengan klep tertutup, tuang $ml ml air ($tempStr°C) merata ke seluruh $doseStr g kopi dalam $durationSec detik.';

      case EditorBrewStyle.vietnamPhin:
        if (phaseType == 'bloom' ||
            lowerTitle.contains('basah') ||
            lowerTitle.contains('pre')) {
          final ml = waterMl > 0 ? waterMl : 20;
          return 'Letakkan Phin di atas gelas berisi susu kental manis, tuang sedikit air panas $ml ml untuk melembapkan $doseStr g kopi selama $durationSec detik.';
        }
        final ml = waterMl > 0 ? waterMl : cumulativeWaterMl;
        return 'Pasang tampar/press Phin perlahan, isi $ml ml air panas ($tempStr°C) lalu tutup dan biarkan menetes lambat selama $durationSec detik.';

      case EditorBrewStyle.cupping:
        if (phaseType == 'break_crust' ||
            lowerTitle.contains('break') ||
            lowerTitle.contains('kerak') ||
            lowerTitle.contains('skim')) {
          return 'Pecahkan kerak kopi di permukaan mangkuk 3x sambil menghirup aroma basah, lalu bersihkan sisa busa dengan 2 sendok dalam $durationSec detik.';
        }
        if (phaseType == 'immersion_steep' ||
            lowerTitle.contains('steep') ||
            lowerTitle.contains('slurp')) {
          return 'Biarkan mangkuk cupping terendam / dievaluasi suhu panas ke hangat ($tempStr°C, $cumulativeWaterMl ml) selama $durationSec detik.';
        }
        final ml = waterMl > 0 ? waterMl : cumulativeWaterMl;
        return 'Tuang $ml ml air panas $tempStr°C cepat & merata ke atas $doseStr g kopi di mangkuk cupping selama $durationSec detik hingga basah penuh.';

      case EditorBrewStyle.japaneseIced:
        if (waterMl <= 0) {
          return 'Biarkan tetesan konsentrat turun ke server es batu agar terjadi flash-chill instan selama $durationSec detik (air $cumulativeWaterMl ml).';
        }
        if (stepIndex == 0 ||
            phaseType == 'bloom' ||
            lowerTitle.contains('bloom')) {
          return 'Tuang $waterMl ml air panas $tempStr°C melingkar untuk bloom $doseStr g kopi selama $durationSec detik (target $cumulativeWaterMl ml).';
        }
        return 'Tuang $waterMl ml air secara spiral perlahan selama $durationSec detik langsung menetes ke atas es batu di server hingga total air $cumulativeWaterMl ml.';

      case EditorBrewStyle.pourOver:
        if (waterMl <= 0) {
          return 'Biarkan fase ekstraksi / drawdown berjalan selama $durationSec detik (total air $cumulativeWaterMl ml).';
        }
        if (stepIndex == 0 ||
            phaseType == 'bloom' ||
            lowerTitle.contains('bloom')) {
          return 'Tuang $waterMl ml air melingkar untuk membasahi bubuk kopi selama $durationSec detik hingga target $cumulativeWaterMl ml.';
        }
        if (isLastStep) {
          return 'Tuang sisa $waterMl ml air perlahan di tengah selama $durationSec detik hingga total $cumulativeWaterMl ml lalu biarkan drawdown.';
        }
        return 'Tuang $waterMl ml air secara spiral perlahan selama $durationSec detik hingga mencapai total $cumulativeWaterMl ml.';
    }
  }

  void syncSmartInstruction({
    required int cumulativeWaterMl,
    required int stepIndex,
    bool isLastStep = false,
    EditorBrewStyle style = EditorBrewStyle.pourOver,
    double coffeeDoseG = 15.0,
    double waterTempC = 92.0,
    bool force = false,
  }) {
    if (!force && isInstructionCustomized) return;
    final waterMl = (int.tryParse(waterCtrl.text.trim()) ?? 0).clamp(0, 5000);
    final durationVal = durationInHours
        ? (int.tryParse(durationCtrl.text.trim()) ?? 16).clamp(1, 72)
        : (int.tryParse(durationCtrl.text.trim()) ?? 30).clamp(1, 3600);
    final nextText = buildSmartInstruction(
      title: titleCtrl.text.trim(),
      waterMl: waterMl,
      durationSec: durationVal,
      cumulativeWaterMl: cumulativeWaterMl,
      stepIndex: stepIndex,
      isLastStep: isLastStep,
      style: style,
      coffeeDoseG: coffeeDoseG,
      waterTempC: waterTempC,
      phaseType: phaseType,
      durationInHours: durationInHours,
    );
    if (instructionCtrl.text != nextText) {
      instructionCtrl.text = nextText;
    }
    if (force) {
      isInstructionCustomized = false;
    }
  }

  void dispose() {
    titleCtrl.dispose();
    durationCtrl.dispose();
    waterCtrl.dispose();
    instructionCtrl.dispose();
  }
}
