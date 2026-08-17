import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/notes/lumen_note.dart';
import '../../models/app_theme_preset.dart';
import '../../models/note.dart';
import '../../providers/notes_provider.dart';
import '../../widgets/app_ui.dart';
import 'note_editor_screen.dart';

class LightScreen extends StatelessWidget {
  const LightScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notes = context.watch<NotesProvider>();
    final desk = notes.desk.where((n) => n.kind != NoteKind.today).toList();
    final warm = desk.where((n) => LumenNote.warmth(n) >= 0.7).toList();
    final cooling = desk.where((n) {
      final w = LumenNote.warmth(n);
      return w >= 0.5 && w < 0.7;
    }).toList();
    final quiet = desk.where((n) => LumenNote.warmth(n) < 0.5).toList();
    final days = _week(notes);

    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t(context, 'light'),
                      style: GoogleFonts.playfairDisplay(fontSize: 28, fontWeight: FontWeight.w600, color: context.lumenAccent),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      LumenNote.promptForHour(DateTime.now().hour),
                      style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary, height: 1.2),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                child: LumenPaper(
                  fill: AppColors.papers[0],
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppStrings.t(context, 'lightWeek'), style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w800, color: context.lumenAccent)),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 92,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (var i = 0; i < days.length; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(child: _DayBar(day: days[i])),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    Expanded(child: _CountPaper(paper: AppColors.papers[0], label: AppStrings.t(context, 'stillWarm'), count: warm.length)),
                    const SizedBox(width: 10),
                    Expanded(child: _CountPaper(paper: AppColors.papers[3], label: AppStrings.t(context, 'cooling'), count: cooling.length)),
                    const SizedBox(width: 10),
                    Expanded(child: _CountPaper(paper: AppColors.papers[4], label: AppStrings.t(context, 'quiet'), count: quiet.length)),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: LumenPaper(
                  fill: context.lumenAccentSoft,
                  onTap: () => _open(context, notes.ensureToday()),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppStrings.t(context, 'statsStreak', {'n': '${notes.todayStreak}'}), style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                            const SizedBox(height: 4),
                            Text(AppStrings.t(context, 'lightOpenToday'), style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: Text(AppStrings.t(context, 'todayPage'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (notes.hasLineForTomorrow)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: LumenPaper(
                    fill: AppColors.papers[0],
                    onTap: AppTabs.goNotes,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppStrings.t(context, 'tomorrowSaved'), style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w800, color: context.lumenAccent)),
                        const SizedBox(height: 4),
                        Text(notes.tomorrowLine ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
                child: Text(AppStrings.t(context, 'lightWarm'), style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w800, color: context.lumenAccent, letterSpacing: 0.4)),
              ),
            ),
            if (warm.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
                  child: Text(AppStrings.t(context, 'lightEmpty'), style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textSecondary, height: 1.4)),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                sliver: SliverList.separated(
                  itemCount: warm.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _WarmPaper(note: warm[i], extras: false, onTap: () => _open(context, warm[i])),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<_DayGlow> _week(NotesProvider notes) {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
      final key = LumenNote.dayKey(day);
      final start = day;
      final end = day.add(const Duration(days: 1));
      final touched = notes.desk.where((n) {
        if (n.kind == NoteKind.today) return n.dayKey == key && n.body.trim().isNotEmpty;
        return !n.updatedAt.isBefore(start) && n.updatedAt.isBefore(end);
      }).toList();
      final warmth = touched.isEmpty ? 0.0 : touched.map(LumenNote.warmth).reduce((a, b) => a + b) / touched.length;
      return _DayGlow(day: day, count: touched.length, warmth: warmth, isToday: i == 6);
    });
  }

  Future<void> _open(BuildContext context, Note note) async {
    final store = context.read<NotesProvider>();
    if (note.locked && store.hasLockPin) {
      final pin = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(AppStrings.t(ctx, 'lockedNote')),
          content: TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, maxLength: 4, decoration: InputDecoration(hintText: AppStrings.t(ctx, 'enterPin'))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.t(ctx, 'skipOnboard'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, store.unlockWith(pin.text)), child: Text(AppStrings.t(ctx, 'unlockNote'))),
          ],
        ),
      );
      if (ok != true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.t(context, 'pinWrong'))));
        }
        return;
      }
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NoteEditorScreen(note: note)));
  }
}

class _DayGlow {
  final DateTime day;
  final int count;
  final double warmth;
  final bool isToday;

  const _DayGlow({required this.day, required this.count, required this.warmth, required this.isToday});
}

class _DayBar extends StatelessWidget {
  final _DayGlow day;

  const _DayBar({required this.day});

  @override
  Widget build(BuildContext context) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final h = day.count == 0 ? 10.0 : (18.0 + day.count * 12).clamp(18.0, 64.0);
    final fill = Color.lerp(AppColors.border, context.lumenAccent, day.count == 0 ? 0.15 : 0.35 + day.warmth * 0.65)!;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          height: h,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          labels[day.day.weekday - 1],
          style: GoogleFonts.nunito(
            fontSize: 11,
            fontWeight: day.isToday ? FontWeight.w800 : FontWeight.w600,
            color: day.isToday ? context.lumenAccent : AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _CountPaper extends StatelessWidget {
  final Color paper;
  final String label;
  final int count;

  const _CountPaper({required this.paper, required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return LumenPaper(
      fill: paper,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$count', style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _WarmPaper extends StatelessWidget {
  final Note note;
  final bool extras;
  final VoidCallback onTap;

  const _WarmPaper({required this.note, required this.extras, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final warmth = LumenNote.warmth(note);
    final paper = LumenNote.wash(NoteMood.of(note.mood).paper(AppColors.paperAt(note.color, extras: extras)), warmth);
    return LumenPaper(
      fill: paper,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(note.preview, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary, height: 1.2)),
          const SizedBox(height: 6),
          Text(LumenNote.warmthLabel(warmth), style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, color: context.lumenAccent)),
        ],
      ),
    );
  }
}
