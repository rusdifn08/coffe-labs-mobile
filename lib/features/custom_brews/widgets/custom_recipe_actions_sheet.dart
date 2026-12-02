import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../services/language_service.dart';
import '../../../theme/app_theme.dart';
import '../models/custom_recipe_card_theme.dart';

Future<void> showCustomRecipeActionsSheet({
  required BuildContext context,
  required Map<String, dynamic> recipe,
  required VoidCallback onBrew,
  required VoidCallback onEdit,
  required VoidCallback onCustomizeTheme,
  required VoidCallback onDuplicate,
  required VoidCallback onDelete,
}) {
  final isEn = LanguageService.isEnglish;
  final title = (recipe['title'] ?? 'Resep Custom').toString();
  final method = (recipe['method'] ?? 'Hario V60').toString();
  final theme = CustomCardThemePreset.resolveTheme(recipe);

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Container(
      decoration: const BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.of(ctx).viewPadding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [theme.gradientStart, theme.gradientEnd],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  CupertinoIcons.flame_fill,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      method,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ActionRowTile(
            key: const Key('recipe_action_brew'),
            icon: CupertinoIcons.play_arrow_solid,
            color: AppTheme.primaryBrown,
            title: isEn ? 'Start Brewing Now' : 'Mulai Seduh Sekarang',
            onTap: () {
              Navigator.pop(ctx);
              onBrew();
            },
          ),
          _ActionRowTile(
            key: const Key('recipe_action_edit'),
            icon: CupertinoIcons.pencil,
            color: const Color(0xFF0369A1),
            title: isEn ? 'Edit / Update Recipe' : 'Edit / Update Resep',
            onTap: () {
              Navigator.pop(ctx);
              onEdit();
            },
          ),
          _ActionRowTile(
            key: const Key('recipe_action_customize'),
            icon: Icons.palette_outlined,
            color: const Color(0xFF7C3AED),
            title: isEn
                ? 'Customize Card Theme & Color'
                : 'Kustomisasi Tema & Warna Kartu',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                _Dot(color: Color(0xFFD97706)),
                _Dot(color: Color(0xFFEC4899)),
                _Dot(color: Color(0xFF10B981)),
                _Dot(color: Color(0xFF0EA5E9)),
              ],
            ),
            onTap: () {
              Navigator.pop(ctx);
              onCustomizeTheme();
            },
          ),
          _ActionRowTile(
            key: const Key('recipe_action_duplicate'),
            icon: CupertinoIcons.doc_on_doc,
            color: const Color(0xFF047857),
            title: isEn
                ? 'Duplicate Recipe (New Variant)'
                : 'Duplikasi Resep (Buat Varian)',
            onTap: () {
              Navigator.pop(ctx);
              onDuplicate();
            },
          ),
          const Divider(height: 18),
          _ActionRowTile(
            key: const Key('recipe_action_delete'),
            icon: CupertinoIcons.trash,
            color: Colors.red.shade600,
            title: isEn ? 'Delete Recipe' : 'Hapus Resep',
            isDestructive: true,
            onTap: () {
              Navigator.pop(ctx);
              onDelete();
            },
          ),
        ],
      ),
    ),
  );
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      margin: const EdgeInsets.only(left: 3),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _ActionRowTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool isDestructive;

  const _ActionRowTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.trailing,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isDestructive ? color : AppTheme.textDark,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
