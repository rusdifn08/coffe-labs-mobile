import '../models/recipe_ingredient_draft.dart';
import '../models/recipe_step_draft.dart';

class EspressoDrinkSubPreset {
  final String id;
  final String label;
  final String defaultTitleHint;
  final double doseG;
  final double yieldG;
  final List<RecipeIngredientDraft> extras;
  final List<RecipeStepDraft> Function() stepBuilder;

  const EspressoDrinkSubPreset({
    required this.id,
    required this.label,
    required this.defaultTitleHint,
    required this.doseG,
    required this.yieldG,
    required this.extras,
    required this.stepBuilder,
  });
}

/// Method-specific blueprint governing parameter labels, grind recommendation,
/// default extra ingredients, and non-blooming step architecture for each of the 18 methods.
class MethodBrewBlueprint {
  final EditorBrewStyle style;
  final String architectureBadge;
  final String sectionStepsTitle;
  final String coffeeLabel;
  final String liquidLabel;
  final String liquidUnit;
  final String tempLabel;
  final double defaultCoffeeG;
  final double defaultLiquid;
  final double defaultIceG;
  final double defaultTempC;
  final double minCoffeeG;
  final double maxCoffeeG;
  final double coffeeStep;
  final double minLiquid;
  final double maxLiquid;
  final double liquidStep;
  final double minTempC;
  final double maxTempC;
  final int? defaultColdBrewHours;
  final String recommendedGrindPreset;
  final bool autoSyncWaterFromSteps;
  final List<RecipeIngredientDraft> defaultExtraIngredients;
  final List<RecipeStepDraft> Function({
    int? coldBrewHours,
    String? espressoSubPresetId,
  }) stepFactory;

  const MethodBrewBlueprint({
    required this.style,
    required this.architectureBadge,
    required this.sectionStepsTitle,
    required this.coffeeLabel,
    required this.liquidLabel,
    required this.liquidUnit,
    required this.tempLabel,
    required this.defaultCoffeeG,
    required this.defaultLiquid,
    required this.defaultIceG,
    required this.defaultTempC,
    this.minCoffeeG = 5.0,
    this.maxCoffeeG = 120.0,
    this.coffeeStep = 0.5,
    this.minLiquid = 20.0,
    this.maxLiquid = 1500.0,
    this.liquidStep = 5.0,
    this.minTempC = 4.0,
    this.maxTempC = 100.0,
    this.defaultColdBrewHours,
    required this.recommendedGrindPreset,
    required this.autoSyncWaterFromSteps,
    this.defaultExtraIngredients = const [],
    required this.stepFactory,
  });

  List<RecipeStepDraft> buildDefaultSteps({
    int? coldBrewHours,
    String? espressoSubPresetId,
  }) {
    final steps = stepFactory(
      coldBrewHours: coldBrewHours,
      espressoSubPresetId: espressoSubPresetId,
    );
    var runningWater = 0;
    for (var i = 0; i < steps.length; i++) {
      runningWater += int.tryParse(steps[i].waterCtrl.text.trim()) ?? 0;
      steps[i].syncSmartInstruction(
        cumulativeWaterMl: runningWater > 0 ? runningWater : defaultLiquid.round(),
        stepIndex: i,
        isLastStep: i == steps.length - 1,
        style: style,
        coffeeDoseG: defaultCoffeeG,
        waterTempC: defaultTempC,
      );
    }
    return steps;
  }

  static List<EspressoDrinkSubPreset> espressoPresets = [
    EspressoDrinkSubPreset(
      id: 'double_espresso',
      label: 'Double Espresso',
      defaultTitleHint: 'Balanced Double Espresso 1:2',
      doseG: 18,
      yieldG: 36,
      extras: const [],
      stepBuilder: () => [
        RecipeStepDraft(
          title: 'Dosing, WDT & Tamping',
          duration: '20',
          water: '0',
          phaseType: 'prep',
        ),
        RecipeStepDraft(
          title: 'Pre-Infusion (2-3 Bar)',
          duration: '6',
          water: '0',
          phaseType: 'preinfusion',
        ),
        RecipeStepDraft(
          title: 'Ekstraksi 9-Bar (Double Shot)',
          duration: '26',
          water: '36',
          phaseType: 'extraction',
        ),
      ],
    ),
    EspressoDrinkSubPreset(
      id: 'caffe_latte',
      label: 'Caffe Latte',
      defaultTitleHint: 'Silky Caffe Latte',
      doseG: 18,
      yieldG: 36,
      extras: const [
        RecipeIngredientDraft(
          id: 'latte_milk',
          name: 'Fresh Milk Pasteurisasi (4°C)',
          amount: 150,
          unit: 'ml',
          iconKey: 'milk',
          role: 'Dairy / Steamed Milk',
        ),
      ],
      stepBuilder: () => [
        RecipeStepDraft(
          title: 'Dosing, WDT & Tamping',
          duration: '20',
          water: '0',
          phaseType: 'prep',
        ),
        RecipeStepDraft(
          title: 'Ekstraksi 9-Bar (Double Espresso)',
          duration: '28',
          water: '36',
          phaseType: 'extraction',
        ),
        RecipeStepDraft(
          title: 'Steaming Microfoam Susu',
          duration: '25',
          water: '150',
          phaseType: 'steam_milk',
        ),
        RecipeStepDraft(
          title: 'Tuang Latte Art & Sajikan',
          duration: '15',
          water: '0',
          phaseType: 'assemble',
        ),
      ],
    ),
    EspressoDrinkSubPreset(
      id: 'cappuccino',
      label: 'Cappuccino',
      defaultTitleHint: 'Classic Velvety Cappuccino',
      doseG: 18,
      yieldG: 36,
      extras: const [
        RecipeIngredientDraft(
          id: 'cap_milk',
          name: 'Fresh Milk Microfoam (65°C)',
          amount: 110,
          unit: 'ml',
          iconKey: 'milk',
          role: 'Dairy / Microfoam Dome',
        ),
        RecipeIngredientDraft(
          id: 'cap_cocoa',
          name: 'Bubuk Kakao Tabur',
          amount: 0,
          unit: 'Secukupnya',
          iconKey: 'topping',
          role: 'Topping / Garnish',
        ),
      ],
      stepBuilder: () => [
        RecipeStepDraft(
          title: 'Dosing, WDT & Tamping',
          duration: '20',
          water: '0',
          phaseType: 'prep',
        ),
        RecipeStepDraft(
          title: 'Ekstraksi 9-Bar (Rich Crema)',
          duration: '28',
          water: '36',
          phaseType: 'extraction',
        ),
        RecipeStepDraft(
          title: 'Steam Busa Susu Tebal',
          duration: '25',
          water: '110',
          phaseType: 'steam_milk',
        ),
        RecipeStepDraft(
          title: 'Tuang Dome & Dusting Kakao',
          duration: '15',
          water: '0',
          phaseType: 'assemble',
        ),
      ],
    ),
    EspressoDrinkSubPreset(
      id: 'iced_americano',
      label: 'Iced Americano',
      defaultTitleHint: 'Crisp Iced Americano',
      doseG: 18,
      yieldG: 36,
      extras: const [
        RecipeIngredientDraft(
          id: 'amer_water',
          name: 'Air Mineral Dingin (4°C)',
          amount: 120,
          unit: 'ml',
          iconKey: 'water',
          role: 'Pelarut Dingin',
        ),
        RecipeIngredientDraft(
          id: 'amer_ice',
          name: 'Es Batu Kristal',
          amount: 100,
          unit: 'g',
          iconKey: 'ice',
          role: 'Pendingin',
        ),
      ],
      stepBuilder: () => [
        RecipeStepDraft(
          title: 'Dosing, WDT & Tamping',
          duration: '20',
          water: '0',
          phaseType: 'prep',
        ),
        RecipeStepDraft(
          title: 'Ekstraksi 9-Bar Double Shot',
          duration: '28',
          water: '36',
          phaseType: 'extraction',
        ),
        RecipeStepDraft(
          title: 'Racik Es Batu & Air Dingin',
          duration: '15',
          water: '120',
          phaseType: 'assemble',
        ),
      ],
    ),
    EspressoDrinkSubPreset(
      id: 'kopi_susu_aren',
      label: 'Es Kopi Susu Aren',
      defaultTitleHint: 'Es Kopi Susu Gula Aren Creamy',
      doseG: 18,
      yieldG: 36,
      extras: const [
        RecipeIngredientDraft(
          id: 'ks_milk',
          name: 'Fresh Milk Dingin (4°C)',
          amount: 120,
          unit: 'ml',
          iconKey: 'milk',
          role: 'Dairy / Susu',
        ),
        RecipeIngredientDraft(
          id: 'ks_aren',
          name: 'Sirup Gula Aren Organik',
          amount: 20,
          unit: 'ml',
          iconKey: 'syrup',
          role: 'Pemanis Aren',
        ),
        RecipeIngredientDraft(
          id: 'ks_ice',
          name: 'Es Batu Kristal',
          amount: 100,
          unit: 'g',
          iconKey: 'ice',
          role: 'Pendingin',
        ),
      ],
      stepBuilder: () => [
        RecipeStepDraft(
          title: 'Dosing, WDT & Tamping',
          duration: '20',
          water: '0',
          phaseType: 'prep',
        ),
        RecipeStepDraft(
          title: 'Ekstraksi 9-Bar Espresso',
          duration: '28',
          water: '36',
          phaseType: 'extraction',
        ),
        RecipeStepDraft(
          title: 'Racik Gula Aren, Es & Susu',
          duration: '15',
          water: '140',
          phaseType: 'assemble',
        ),
      ],
    ),
    EspressoDrinkSubPreset(
      id: 'iced_mocha',
      label: 'Iced Mocha',
      defaultTitleHint: 'Dark Chocolate Iced Mocha',
      doseG: 18,
      yieldG: 36,
      extras: const [
        RecipeIngredientDraft(
          id: 'mocha_choc',
          name: 'Saus Dark Chocolate 70%',
          amount: 25,
          unit: 'ml',
          iconKey: 'chocolate',
          role: 'Saus Cokelat',
        ),
        RecipeIngredientDraft(
          id: 'mocha_milk',
          name: 'Fresh Milk Dingin (4°C)',
          amount: 130,
          unit: 'ml',
          iconKey: 'milk',
          role: 'Dairy / Susu',
        ),
        RecipeIngredientDraft(
          id: 'mocha_ice',
          name: 'Es Batu Kristal',
          amount: 90,
          unit: 'g',
          iconKey: 'ice',
          role: 'Pendingin',
        ),
      ],
      stepBuilder: () => [
        RecipeStepDraft(
          title: 'Dosing, WDT & Tamping',
          duration: '20',
          water: '0',
          phaseType: 'prep',
        ),
        RecipeStepDraft(
          title: 'Ekstraksi 9-Bar & Leleh Cokelat',
          duration: '28',
          water: '36',
          phaseType: 'extraction',
        ),
        RecipeStepDraft(
          title: 'Tuang Susu Dingin & Es Batu',
          duration: '15',
          water: '130',
          phaseType: 'assemble',
        ),
      ],
    ),
  ];

  static EspressoDrinkSubPreset findEspressoPreset(String? id) {
    for (final p in espressoPresets) {
      if (p.id == id) return p;
    }
    return espressoPresets.first;
  }

  static MethodBrewBlueprint forMethodId(
    String methodId, {
    String? espressoSubPresetId,
  }) {
    final id = methodId.trim().toLowerCase();

    if (id == 'espresso' || id.contains('espresso')) {
      final preset = findEspressoPreset(espressoSubPresetId);
      return MethodBrewBlueprint(
        style: EditorBrewStyle.espresso,
        architectureBadge: 'Espresso Barista (9-Bar)',
        sectionStepsTitle: '5. Tahapan Barista Espresso',
        coffeeLabel: 'Dose Kopi',
        liquidLabel: 'Target Yield',
        liquidUnit: 'g',
        tempLabel: 'Suhu Boiler',
        defaultCoffeeG: preset.doseG,
        defaultLiquid: preset.yieldG,
        defaultIceG: 0,
        defaultTempC: 93,
        minCoffeeG: 7,
        maxCoffeeG: 26,
        coffeeStep: 0.5,
        minLiquid: 15,
        maxLiquid: 120,
        liquidStep: 2,
        minTempC: 85,
        maxTempC: 96,
        recommendedGrindPreset: 'Fine',
        autoSyncWaterFromSteps: false,
        defaultExtraIngredients: preset.extras,
        stepFactory: ({coldBrewHours, espressoSubPresetId}) {
          final target = findEspressoPreset(espressoSubPresetId ?? preset.id);
          return target.stepBuilder();
        },
      );
    }

    if (id == 'cold_brew' || id.contains('cold')) {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.coldBrew,
        architectureBadge: 'Cold Brew & Alarm OS',
        sectionStepsTitle: '5. Tahapan Cold Brew',
        coffeeLabel: 'Biji Kasar',
        liquidLabel: 'Air Dingin',
        liquidUnit: 'ml',
        tempLabel: 'Suhu Rendam',
        defaultCoffeeG: 50,
        defaultLiquid: 500,
        defaultIceG: 0,
        defaultTempC: 4,
        minCoffeeG: 15,
        maxCoffeeG: 250,
        coffeeStep: 5,
        minLiquid: 150,
        maxLiquid: 3000,
        liquidStep: 25,
        minTempC: 2,
        maxTempC: 28,
        defaultColdBrewHours: 16,
        recommendedGrindPreset: 'Coarse+',
        autoSyncWaterFromSteps: false,
        defaultExtraIngredients: const [],
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Giling Kasar+ & Hidrasi Air',
            duration: '60',
            water: '500',
            phaseType: 'prep',
          ),
          RecipeStepDraft(
            title: 'Rendam Dingin Kulkas (4°C)',
            duration: (coldBrewHours ?? 16).toString(),
            water: '0',
            phaseType: 'cold_steep',
            durationInHours: true,
          ),
          RecipeStepDraft(
            title: 'Penyaringan Ganda & Botol',
            duration: '120',
            water: '0',
            phaseType: 'filter',
          ),
        ],
      );
    }

    if (id == 'syphon' || id.contains('syphon') || id.contains('siphon')) {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.syphon,
        architectureBadge: 'Syphon Vacuum Pot',
        sectionStepsTitle: '5. Tahapan Syphon Vakum',
        coffeeLabel: 'Kopi',
        liquidLabel: 'Air Bejana',
        liquidUnit: 'ml',
        tempLabel: 'Suhu Kontak',
        defaultCoffeeG: 20,
        defaultLiquid: 300,
        defaultIceG: 0,
        defaultTempC: 92,
        minCoffeeG: 10,
        maxCoffeeG: 40,
        coffeeStep: 1,
        minLiquid: 150,
        maxLiquid: 600,
        liquidStep: 10,
        minTempC: 85,
        maxTempC: 96,
        recommendedGrindPreset: 'Medium-Fine',
        autoSyncWaterFromSteps: false,
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Panaskan Air Bejana Bawah',
            duration: '90',
            water: '300',
            phaseType: 'heat',
          ),
          RecipeStepDraft(
            title: 'Imersi & Cross-Paddle Stir',
            duration: '50',
            water: '0',
            phaseType: 'immersion_steep',
          ),
          RecipeStepDraft(
            title: 'Matikan Api & Vacuum Drawdown',
            duration: '45',
            water: '0',
            phaseType: 'vacuum_drawdown',
          ),
        ],
      );
    }

    if (id == 'moka_pot' || id.contains('moka')) {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.mokaPot,
        architectureBadge: 'Stovetop Moka Pot',
        sectionStepsTitle: '5. Tahapan Moka Pot',
        coffeeLabel: 'Kopi Basket',
        liquidLabel: 'Air Boiler',
        liquidUnit: 'ml',
        tempLabel: 'Air Awal',
        defaultCoffeeG: 16,
        defaultLiquid: 150,
        defaultIceG: 0,
        defaultTempC: 80,
        minCoffeeG: 8,
        maxCoffeeG: 30,
        coffeeStep: 1,
        minLiquid: 60,
        maxLiquid: 350,
        liquidStep: 10,
        minTempC: 60,
        maxTempC: 95,
        recommendedGrindPreset: 'Medium-Fine',
        autoSyncWaterFromSteps: false,
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Isi Air Boiler & Pasang Basket',
            duration: '30',
            water: '150',
            phaseType: 'heat',
          ),
          RecipeStepDraft(
            title: 'Api Kecil — Aliran Kopi Emas',
            duration: '120',
            water: '0',
            phaseType: 'extraction',
          ),
          RecipeStepDraft(
            title: 'Cut-Off Dingin Anti Sputtering',
            duration: '20',
            water: '0',
            phaseType: 'press',
          ),
        ],
      );
    }

    if (id == 'turkish_coffee' || id.contains('turkish')) {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.turkish,
        architectureBadge: 'Turkish Cezve / Ibrik',
        sectionStepsTitle: '5. Tahapan Kopi Turki',
        coffeeLabel: 'Bubuk Halus',
        liquidLabel: 'Air Cezve',
        liquidUnit: 'ml',
        tempLabel: 'Air Awal',
        defaultCoffeeG: 8,
        defaultLiquid: 80,
        defaultIceG: 0,
        defaultTempC: 25,
        minCoffeeG: 5,
        maxCoffeeG: 24,
        coffeeStep: 1,
        minLiquid: 50,
        maxLiquid: 240,
        liquidStep: 5,
        minTempC: 15,
        maxTempC: 40,
        recommendedGrindPreset: 'Fine',
        autoSyncWaterFromSteps: false,
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Campur Kopi & Air (Aduk 1x)',
            duration: '25',
            water: '80',
            phaseType: 'prep',
          ),
          RecipeStepDraft(
            title: 'Api Lilin — Bangun Busa Köpük',
            duration: '110',
            water: '0',
            phaseType: 'heat',
          ),
          RecipeStepDraft(
            title: 'Busa Naik — Angkat & Tuang',
            duration: '20',
            water: '0',
            phaseType: 'press',
          ),
        ],
      );
    }

    if (id == 'french_press') {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.frenchPress,
        architectureBadge: 'French Press Immersion',
        sectionStepsTitle: '5. Tahapan French Press',
        coffeeLabel: 'Kopi',
        liquidLabel: 'Air Panas',
        liquidUnit: 'ml',
        tempLabel: 'Suhu Air',
        defaultCoffeeG: 18,
        defaultLiquid: 270,
        defaultIceG: 0,
        defaultTempC: 94,
        recommendedGrindPreset: 'Coarse',
        autoSyncWaterFromSteps: false,
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Tuang Penuh Air Panas',
            duration: '30',
            water: '270',
            phaseType: 'pour',
          ),
          RecipeStepDraft(
            title: 'Steep & Endapkan Ampas',
            duration: '210',
            water: '0',
            phaseType: 'immersion_steep',
          ),
          RecipeStepDraft(
            title: 'Break Crust & Press Plunger',
            duration: '30',
            water: '0',
            phaseType: 'press',
          ),
        ],
      );
    }

    if (id == 'aeropress') {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.aeropress,
        architectureBadge: 'AeroPress Pressure',
        sectionStepsTitle: '5. Tahapan AeroPress',
        coffeeLabel: 'Kopi',
        liquidLabel: 'Air Panas',
        liquidUnit: 'ml',
        tempLabel: 'Suhu Air',
        defaultCoffeeG: 16,
        defaultLiquid: 220,
        defaultIceG: 0,
        defaultTempC: 90,
        recommendedGrindPreset: 'Medium-Fine',
        autoSyncWaterFromSteps: false,
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Tuang Air & Aduk Ringan',
            duration: '30',
            water: '220',
            phaseType: 'pour',
          ),
          RecipeStepDraft(
            title: 'Steep Tertutup (Perendaman)',
            duration: '65',
            water: '0',
            phaseType: 'immersion_steep',
          ),
          RecipeStepDraft(
            title: 'Press Plunger Lembut',
            duration: '35',
            water: '0',
            phaseType: 'press',
          ),
        ],
      );
    }

    if (id == 'clever') {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.clever,
        architectureBadge: 'Steep & Release Valve',
        sectionStepsTitle: '5. Tahapan Steep & Release',
        coffeeLabel: 'Kopi',
        liquidLabel: 'Air Panas',
        liquidUnit: 'ml',
        tempLabel: 'Suhu Air',
        defaultCoffeeG: 16,
        defaultLiquid: 250,
        defaultIceG: 0,
        defaultTempC: 92,
        recommendedGrindPreset: 'Medium',
        autoSyncWaterFromSteps: false,
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Klep Tutup — Tuang Penuh',
            duration: '30',
            water: '250',
            phaseType: 'pour',
          ),
          RecipeStepDraft(
            title: 'Steep Rendam & Swirl Ringan',
            duration: '120',
            water: '0',
            phaseType: 'immersion_steep',
          ),
          RecipeStepDraft(
            title: 'Buka Klep & Release Drain',
            duration: '45',
            water: '0',
            phaseType: 'press',
          ),
        ],
      );
    }

    if (id == 'vietnam_drip' || id.contains('phin')) {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.vietnamPhin,
        architectureBadge: 'Vietnam Phin Slow Drip',
        sectionStepsTitle: '5. Tahapan Vietnam Phin',
        coffeeLabel: 'Kopi Phin',
        liquidLabel: 'Air Panas',
        liquidUnit: 'ml',
        tempLabel: 'Suhu Air',
        defaultCoffeeG: 18,
        defaultLiquid: 110,
        defaultIceG: 0,
        defaultTempC: 93,
        recommendedGrindPreset: 'Medium-Fine',
        autoSyncWaterFromSteps: false,
        defaultExtraIngredients: const [
          RecipeIngredientDraft(
            id: 'phin_skm',
            name: 'Susu Kental Manis',
            amount: 25,
            unit: 'ml',
            iconKey: 'milk',
            role: 'Dairy / Pemanis Gelas',
          ),
        ],
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Siapkan SKM & Pre-Wet Kopi',
            duration: '25',
            water: '20',
            phaseType: 'bloom',
          ),
          RecipeStepDraft(
            title: 'Pasang Tampar & Isi Phin Penuh',
            duration: '210',
            water: '90',
            phaseType: 'pour',
          ),
        ],
      );
    }

    if (id == 'cupping') {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.cupping,
        architectureBadge: 'SCA Cupping Protocol',
        sectionStepsTitle: '5. Tahapan SCA Cupping',
        coffeeLabel: 'Kopi Bowl',
        liquidLabel: 'Air Mangkuk',
        liquidUnit: 'ml',
        tempLabel: 'Suhu Air',
        defaultCoffeeG: 12,
        defaultLiquid: 200,
        defaultIceG: 0,
        defaultTempC: 93,
        recommendedGrindPreset: 'Medium-Coarse',
        autoSyncWaterFromSteps: false,
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Tuang Air Cepat ke Mangkuk',
            duration: '20',
            water: '200',
            phaseType: 'pour',
          ),
          RecipeStepDraft(
            title: 'Steep Kerak Kopi (4 Menit)',
            duration: '240',
            water: '0',
            phaseType: 'immersion_steep',
          ),
          RecipeStepDraft(
            title: 'Break Crust 3x & Skim Busa',
            duration: '45',
            water: '0',
            phaseType: 'break_crust',
          ),
        ],
      );
    }

    if (id == 'japanese_drip') {
      return MethodBrewBlueprint(
        style: EditorBrewStyle.japaneseIced,
        architectureBadge: 'Flash Chill Iced Filter',
        sectionStepsTitle: '5. Tahapan Japanese Iced',
        coffeeLabel: 'Kopi',
        liquidLabel: 'Air Panas',
        liquidUnit: 'ml',
        tempLabel: 'Suhu Air',
        defaultCoffeeG: 16,
        defaultLiquid: 150,
        defaultIceG: 90,
        defaultTempC: 93,
        recommendedGrindPreset: 'Medium-Fine',
        autoSyncWaterFromSteps: true,
        defaultExtraIngredients: const [
          RecipeIngredientDraft(
            id: 'jp_ice',
            name: 'Es Batu Server (Flash Chill)',
            amount: 90,
            unit: 'g',
            iconKey: 'ice',
            role: 'Flash Chill Ice',
          ),
        ],
        stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
          RecipeStepDraft(
            title: 'Bloom Cepat',
            duration: '35',
            water: '45',
            phaseType: 'bloom',
          ),
          RecipeStepDraft(
            title: 'Tuangan Pertama ke Es',
            duration: '35',
            water: '55',
            phaseType: 'pour',
          ),
          RecipeStepDraft(
            title: 'Tuangan Penutup Konsentrat',
            duration: '35',
            water: '50',
            phaseType: 'pour',
          ),
        ],
      );
    }

    // Default: Percolation Manual Pour-Over (V60, Kalita Wave, Origami, Chemex, Bee House, Bonmac, Drip Maker)
    final isFlat = id == 'kalita_wave' || id == 'bee_house' || id == 'bonmac';
    return MethodBrewBlueprint(
      style: EditorBrewStyle.pourOver,
      architectureBadge: isFlat ? 'Flat-Bottom Filter' : 'Manual Pour-Over',
      sectionStepsTitle: '5. Tahapan Tuangan (Steps)',
      coffeeLabel: 'Kopi',
      liquidLabel: 'Air Panas',
      liquidUnit: 'ml',
      tempLabel: 'Suhu Air',
      defaultCoffeeG: 15,
      defaultLiquid: 225,
      defaultIceG: 0,
      defaultTempC: 92,
      recommendedGrindPreset: isFlat ? 'Medium' : 'Medium-Fine',
      autoSyncWaterFromSteps: true,
      stepFactory: ({coldBrewHours, espressoSubPresetId}) => [
        RecipeStepDraft(
          title: 'Bloom',
          duration: '40',
          water: '50',
          phaseType: 'bloom',
        ),
        RecipeStepDraft(
          title: 'Second Pour',
          duration: '40',
          water: '85',
          phaseType: 'pour',
        ),
        RecipeStepDraft(
          title: 'Final Pour & Drawdown',
          duration: '40',
          water: '90',
          phaseType: 'pour',
        ),
      ],
    );
  }
}
