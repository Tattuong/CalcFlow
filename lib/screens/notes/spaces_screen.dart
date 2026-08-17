import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../models/app_theme_preset.dart';
import '../../models/note.dart';
import '../../providers/notes_provider.dart';
import '../../providers/shop_provider.dart';
import 'note_tray_screen.dart';

class SpacesScreen extends StatelessWidget {
  const SpacesScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final shop = context.read<ShopProvider>();
    if (!shop.hasOpenSpaces) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t(context, 'spaceLocked'))),
      );
      return;
    }
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(AppStrings.t(ctx, 'addSpace'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: AppStrings.t(ctx, 'spaceName')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(AppStrings.t(ctx, 'skipOnboard'))),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(AppStrings.t(ctx, 'addSpace')),
          ),
        ],
      ),
    );
    if (name == null || !context.mounted) return;
    await context.read<NotesProvider>().addSpace(name, allowed: true);
  }

  Future<void> _leaveTomorrow(BuildContext context) async {
    final notes = context.read<NotesProvider>();
    final controller = TextEditingController(text: notes.hasLineForTomorrow ? notes.tomorrowLine : '');
    final line = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(AppStrings.t(ctx, 'tomorrow'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: InputDecoration(hintText: AppStrings.t(ctx, 'tomorrowHint')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(AppStrings.t(ctx, 'skipOnboard'))),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(AppStrings.t(ctx, 'tomorrowLeave')),
          ),
        ],
      ),
    );
    if (line == null || !context.mounted) return;
    await notes.leaveForTomorrow(line);
  }

  @override
  Widget build(BuildContext context) {
    final notes = context.watch<NotesProvider>();

    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.t(context, 'spaces'),
                    style: GoogleFonts.playfairDisplay(fontSize: 30, fontWeight: FontWeight.w600, color: context.lumenAccent),
                  ),
                ),
                Material(
                  color: context.lumenAccent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _add(context),
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(Icons.add_rounded, color: AppColors.onGold),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _TomorrowStack(
              waiting: notes.hasLineForTomorrow ? notes.tomorrowLine : null,
              onTap: () => _leaveTomorrow(context),
            ),
            const SizedBox(height: 14),
            for (final space in notes.spaces)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _SpaceStack(
                  space: space,
                  count: notes.countIn(space.id),
                  onTap: () {
                    notes.setQuery('');
                    notes.setSpaceFilter(space.id);
                    AppTabs.goNotes();
                  },
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(label: Text(AppStrings.t(context, 'due')), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NoteTrayScreen(tray: NoteTray.due)))),
                ActionChip(label: Text(AppStrings.t(context, 'flagged')), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NoteTrayScreen(tray: NoteTray.flagged)))),
                ActionChip(label: Text(AppStrings.t(context, 'archived')), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NoteTrayScreen(tray: NoteTray.archive)))),
                ActionChip(label: Text(AppStrings.t(context, 'trash')), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NoteTrayScreen(tray: NoteTray.trash)))),
                ActionChip(label: Text(AppStrings.t(context, 'pastDays')), onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NoteTrayScreen(tray: NoteTray.past)))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TomorrowStack extends StatelessWidget {
  final String? waiting;
  final VoidCallback onTap;

  const _TomorrowStack({required this.waiting, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final face = context.lumenAccent;
    return _PaperStack(
      face: face,
      mid: Color.lerp(face, const Color(0xFF5A4A38), 0.18)!,
      back: Color.lerp(face, const Color(0xFF5A4A38), 0.32)!,
      onTap: onTap,
      child: Row(
        children: [
          const Icon(Icons.wb_sunny_outlined, color: Colors.white, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.t(context, 'tomorrow'), style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                Text(
                  waiting == null || waiting!.isEmpty ? AppStrings.t(context, 'tomorrowHint') : waiting!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpaceStack extends StatelessWidget {
  final NoteSpace space;
  final int count;
  final VoidCallback onTap;

  const _SpaceStack({required this.space, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final face = _face(space);
    return _PaperStack(
      face: face,
      mid: Color.lerp(face, const Color(0xFF5A4A38), 0.18)!,
      back: Color.lerp(face, const Color(0xFF5A4A38), 0.32)!,
      onTap: onTap,
      child: Row(
        children: [
          Icon(_icon(space.id), color: Colors.white, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Text(space.name, style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Text(
              '$count',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: face, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  static Color _face(NoteSpace space) {
    return switch (space.id) {
      'travel' => const Color(0xFFE39B74),
      'home' => const Color(0xFF6FBA94),
      'work' => const Color(0xFF6FA8D4),
      'later' => const Color(0xFFA48CC8),
      'ideas' => const Color(0xFFD2A04E),
      _ => Color.lerp(AppColors.paperAt(space.color), AppColors.primaryMuted, 0.45) ?? AppColors.primary,
    };
  }

  static IconData _icon(String id) {
    return switch (id) {
      'travel' => Icons.luggage_outlined,
      'home' => Icons.home_outlined,
      'work' => Icons.desktop_windows_outlined,
      'later' => Icons.schedule_rounded,
      'ideas' => Icons.auto_awesome_outlined,
      _ => Icons.layers_outlined,
    };
  }
}

class _PaperStack extends StatelessWidget {
  final Color face;
  final Color mid;
  final Color back;
  final VoidCallback onTap;
  final Widget child;

  const _PaperStack({
    required this.face,
    required this.mid,
    required this.back,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final skin = context.watch<ShopProvider>().activeCardStyle;
    final r = skin.paperRadius(18);
    return SizedBox(
      height: 92,
      child: Stack(
        children: [
          Positioned(
            left: 14,
            right: 14,
            top: 16,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(color: back, borderRadius: BorderRadius.circular(r - 2)),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            top: 8,
            bottom: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(color: mid, borderRadius: BorderRadius.circular(r - 2)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 12,
            child: Material(
              color: face,
              borderRadius: BorderRadius.circular(r),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(r),
                child: DecoratedBox(
                  decoration: skin.neonGlow
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(r),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 1.4),
                        )
                      : const BoxDecoration(),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
