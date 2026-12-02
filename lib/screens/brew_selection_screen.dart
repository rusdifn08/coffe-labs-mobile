import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/utils/auth_navigation_helper.dart';
import '../features/custom_brews/widgets/custom_brew_floating_dock.dart';
import '../features/custom_brews/widgets/custom_brews_tools_sheet.dart';
import '../features/custom_brews/widgets/custom_card_theme_sheet.dart';
import '../features/custom_brews/widgets/custom_recipe_actions_sheet.dart';
import '../features/custom_brews/widgets/custom_recipe_pro_card.dart';
import '../features/recipes/controllers/recipe_list_controller.dart';
import '../features/voice_recipe/domain/voice_recipe_models.dart';
import '../features/voice_recipe/presentation/screens/voice_recipe_creator_sheet.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';
import '../services/trial_service.dart';
import '../theme/app_theme.dart';
import 'add_recipe_screen.dart';
import 'brew_timer_screen.dart';
import 'recipe_detail_screen.dart';

/// Halaman Resep Custom Saya dengan Floating Voice + Add Dock, Card Berwarna Custom, dan Menu Tools 3-Garis.
class BrewSelectionScreen extends ConsumerWidget {
  const BrewSelectionScreen({super.key});

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    Map<String, dynamic>? initialRecipe,
    bool isEditMode = false,
  }) async {
    final didSave = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddRecipeScreen(
          initialRecipe: initialRecipe,
          isEditMode: isEditMode,
        ),
      ),
    );
    if (didSave == true) {
      ref.read(recipeListControllerProvider.notifier).refreshRecipes();
    }
  }

  Future<void> _startBrew(BuildContext context, Map<String, dynamic> recipe) async {
    final canBrew = await TrialService.canBrew();
    if (!context.mounted) return;
    if (!canBrew) {
      final remaining = await TrialService.getRemainingLockDuration();
      if (!context.mounted) return;
      final days = remaining != null ? (remaining.inDays + 1) : 7;
      final isEn = LanguageService.isEnglish;
      TrialService.showLockedDialog(
        context: context,
        title: isEn ? 'Trial Brew Limit Reached' : 'Batas Seduh Trial Tercapai',
        message: isEn
            ? 'You have reached the 10-brew limit on trial mode. Brewing is locked for 1 week ($days days remaining).\n\nPlease log in or sign up with an Admin-approved account to brew without limits!'
            : 'Anda telah mencapai batas 10 kali seduh pada mode trial. Fitur seduh terkunci selama 1 minggu ($days hari tersisa).\n\nSilakan login atau daftar akun resmi yang disetujui Admin untuk seduh tanpa batas!',
        onLoginTap: () => AuthNavigationHelper.openLoginScreen(context),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BrewTimerScreen(recipeData: recipe)),
    );
  }

  Future<void> _openCardActions(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> recipe,
  ) async {
    final int id = (recipe['id'] as num?)?.toInt() ?? 1;
    final String title = (recipe['title'] ?? 'Resep Custom').toString();

    await showCustomRecipeActionsSheet(
      context: context,
      recipe: recipe,
      onBrew: () => _startBrew(context, recipe),
      onEdit: () => _openEditor(context, ref, initialRecipe: recipe, isEditMode: true),
      onCustomizeTheme: () async {
        final updated = await showCustomCardThemeSheet(context, recipe: recipe);
        if (updated == true) {
          ref.read(recipeListControllerProvider.notifier).refreshRecipes();
        }
      },
      onDuplicate: () => _openEditor(context, ref, initialRecipe: recipe, isEditMode: false),
      onDelete: () => _confirmDelete(context, ref, id, title),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipesAsync = ref.watch(recipeListControllerProvider);
    final mediaQuery = MediaQuery.of(context);
    final useSideNav =
        mediaQuery.orientation == Orientation.landscape || mediaQuery.size.width >= 750;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Custom Brews'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton(
              key: const Key('brew_selection_tools_menu_btn'),
              tooltip: 'Tools & Kalkulator Seduh',
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.primaryBrown.withValues(alpha: 0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(
                Icons.menu_rounded,
                color: AppTheme.primaryBrown,
                size: 22,
              ),
              onPressed: () => showCustomBrewsToolsSheet(
                context,
                onOpenAddRecipe: () => _openEditor(context, ref),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          recipesAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryBrown),
            ),
            error: (err, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error: $err',
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            ),
            data: (allRecipes) {
              final myRecipes =
                  allRecipes.where((r) => r['isCustom'] == true).toList();

              if (myRecipes.isEmpty) {
                return _buildEmptyState();
              }

              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 136),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 260,
                  mainAxisExtent: 256,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                ),
                itemCount: myRecipes.length,
                itemBuilder: (context, index) {
                  final recipe = ApiService.sanitizeRecipe(myRecipes[index]);
                  return CustomRecipeProCard(
                    rawRecipe: recipe,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RecipeDetailScreen(recipeData: recipe),
                        ),
                      );
                    },
                    onBrewTap: () => _startBrew(context, recipe),
                    onEditTap: () => _openEditor(
                      context,
                      ref,
                      initialRecipe: recipe,
                      isEditMode: true,
                    ),
                    onOpenActions: () => _openCardActions(context, ref, recipe),
                  );
                },
              );
            },
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: useSideNav ? 20 : 34,
            child: Center(
              child: CustomBrewFloatingDock(
                onVoiceTap: () => showVoiceRecipeCreatorSheet(
                  context,
                  initialMode: VoiceCommandMode.createRecipe,
                ),
                onAddTap: () => _openEditor(context, ref),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isEn = LanguageService.isEnglish;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 120),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: AppTheme.primaryBrown.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.16),
                ),
              ),
              child: const Icon(
                CupertinoIcons.doc_text_search,
                size: 36,
                color: AppTheme.primaryBrown,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isEn ? 'No Custom Recipes Yet' : 'Belum Ada Resep Custom',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isEn
                  ? 'Tap Voice AI or + below to create your first precision brew recipe.'
                  : 'Tekan tombol Voice AI atau + di bawah untuk membuat resep seduh pertama Anda.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, int id, String title) {
    final isEn = LanguageService.isEnglish;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEn ? 'Delete Recipe?' : 'Hapus Resep?'),
        content: Text(
          isEn
              ? 'Are you sure you want to delete recipe "$title"?'
              : 'Yakin ingin menghapus resep "$title"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isEn ? 'Cancel' : 'Batal'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(recipeListControllerProvider.notifier).deleteRecipe(id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isEn ? 'Recipe deleted successfully' : 'Resep berhasil dihapus',
                    ),
                  ),
                );
              }
            },
            child: Text(
              isEn ? 'Delete' : 'Hapus',
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
