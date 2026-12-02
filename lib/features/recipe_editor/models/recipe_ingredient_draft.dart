import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Editable ingredient row draft used inside the recipe editor and exported directly
/// to `payload['ingredients']` (matching [RecipeSanitizer] & [RecipeIngredientsCard]).
class RecipeIngredientDraft {
  final String id;
  final String name;
  final int amount;
  final String unit;
  final String iconKey;
  final String role;
  final bool isLockedCore;

  const RecipeIngredientDraft({
    required this.id,
    required this.name,
    required this.amount,
    this.unit = 'ml',
    this.iconKey = 'coffee_beans',
    this.role = 'Bahan Tambahan',
    this.isLockedCore = false,
  });

  RecipeIngredientDraft copyWith({
    String? id,
    String? name,
    int? amount,
    String? unit,
    String? iconKey,
    String? role,
    bool? isLockedCore,
  }) {
    return RecipeIngredientDraft(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      unit: unit ?? this.unit,
      iconKey: iconKey ?? this.iconKey,
      role: role ?? this.role,
      isLockedCore: isLockedCore ?? this.isLockedCore,
    );
  }

  String get formattedAmount {
    if (amount <= 0) {
      return unit.trim().isEmpty ? 'Secukupnya' : unit;
    }
    return '$amount $unit'.trim();
  }

  Map<String, dynamic> toPayloadJson() => {
        'name': name.trim().isEmpty ? 'Bahan Kopi' : name.trim(),
        'amount': formattedAmount,
        'role': role,
        'icon': iconKey,
      };

  factory RecipeIngredientDraft.fromRawMap(
    Map<dynamic, dynamic> raw, {
    required int index,
  }) {
    final rawName = raw['name']?.toString().trim() ?? 'Bahan';
    final rawAmt = raw['amount']?.toString().trim() ?? '';
    final matchNum = RegExp(r'(\d+)').firstMatch(rawAmt);
    final parsedAmt = matchNum != null ? (int.tryParse(matchNum.group(1)!) ?? 0) : 0;
    var parsedUnit = rawAmt.replaceAll(RegExp(r'\d+'), '').trim();
    if (parsedUnit.isEmpty) {
      parsedUnit = parsedAmt > 0 ? 'ml' : 'Secukupnya';
    }
    return RecipeIngredientDraft(
      id: 'ing_${index}_${rawName.hashCode}',
      name: rawName,
      amount: parsedAmt,
      unit: parsedUnit,
      iconKey: raw['icon']?.toString().trim().isNotEmpty == true
          ? raw['icon'].toString().trim()
          : 'coffee_beans',
      role: raw['role']?.toString().trim().isNotEmpty == true
          ? raw['role'].toString().trim()
          : 'Bahan Tambahan',
    );
  }

  static IconData iconForKey(String key) {
    switch (key.toLowerCase()) {
      case 'coffee_beans':
        return Icons.coffee_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'milk':
        return Icons.local_cafe_rounded;
      case 'syrup':
        return Icons.invert_colors_rounded;
      case 'chocolate':
        return Icons.cookie_rounded;
      case 'ice':
        return CupertinoIcons.snow;
      case 'icecream':
        return Icons.icecream_rounded;
      case 'citrus':
        return Icons.eco_rounded;
      case 'topping':
        return Icons.auto_awesome_rounded;
      default:
        return Icons.check_circle_outline_rounded;
    }
  }

  static Color colorForKey(String key) {
    switch (key.toLowerCase()) {
      case 'coffee_beans':
        return const Color(0xFF5C3A21);
      case 'water':
        return Colors.blueAccent;
      case 'milk':
        return Colors.deepOrangeAccent;
      case 'syrup':
        return const Color(0xFFD97706);
      case 'chocolate':
        return const Color(0xFF5D4037);
      case 'ice':
        return Colors.cyan;
      case 'icecream':
        return Colors.pinkAccent;
      case 'citrus':
        return Colors.green;
      case 'topping':
        return Colors.purple;
      default:
        return const Color(0xFF5C3A21);
    }
  }

  /// Curated quick-add ingredients for Espresso drinks, Cold Brew blends, Vietnam Phin & Iced signatures.
  static const List<RecipeIngredientDraft> quickAddPresets = [
    RecipeIngredientDraft(
      id: 'preset_fresh_milk',
      name: 'Fresh Milk Pasteurisasi (4°C)',
      amount: 150,
      unit: 'ml',
      iconKey: 'milk',
      role: 'Dairy / Susu',
    ),
    RecipeIngredientDraft(
      id: 'preset_oat_milk',
      name: 'Oat Milk Barista Edition',
      amount: 150,
      unit: 'ml',
      iconKey: 'milk',
      role: 'Plant-Based Milk',
    ),
    RecipeIngredientDraft(
      id: 'preset_skm',
      name: 'Susu Kental Manis',
      amount: 25,
      unit: 'ml',
      iconKey: 'milk',
      role: 'Dairy / Pemanis',
    ),
    RecipeIngredientDraft(
      id: 'preset_gula_aren',
      name: 'Sirup Gula Aren Organik',
      amount: 20,
      unit: 'ml',
      iconKey: 'syrup',
      role: 'Pemanis / Sirup',
    ),
    RecipeIngredientDraft(
      id: 'preset_ice',
      name: 'Es Batu Kristal',
      amount: 100,
      unit: 'g',
      iconKey: 'ice',
      role: 'Pendingin',
    ),
    RecipeIngredientDraft(
      id: 'preset_cold_water',
      name: 'Air Dingin / Mineral (4°C)',
      amount: 120,
      unit: 'ml',
      iconKey: 'water',
      role: 'Pelarut Dingin',
    ),
    RecipeIngredientDraft(
      id: 'preset_choco',
      name: 'Saus Dark Chocolate 70%',
      amount: 25,
      unit: 'ml',
      iconKey: 'chocolate',
      role: 'Saus Cokelat',
    ),
    RecipeIngredientDraft(
      id: 'preset_vanilla_syrup',
      name: 'Sirup Vanila / Hazelnut',
      amount: 15,
      unit: 'ml',
      iconKey: 'syrup',
      role: 'Perisa Sirup',
    ),
    RecipeIngredientDraft(
      id: 'preset_citrus',
      name: 'Jeruk / Lemon Slice / Yuzu',
      amount: 15,
      unit: 'ml',
      iconKey: 'citrus',
      role: 'Infusi Citrus',
    ),
    RecipeIngredientDraft(
      id: 'preset_cocoa_powder',
      name: 'Bubuk Kakao Tabur',
      amount: 0,
      unit: 'Secukupnya',
      iconKey: 'topping',
      role: 'Topping / Garnish',
    ),
  ];
}
