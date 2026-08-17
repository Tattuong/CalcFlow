import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/services/sound_service.dart';
import '../../models/app_theme_preset.dart';
import '../../providers/calc_provider.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final historyStamp = context.select<CalcProvider, int>((c) {
      final h = c.history;
      if (h.isEmpty) return 0;
      return Object.hash(h.length, h.first.atMs, h.last.atMs);
    });
    final calc = context.read<CalcProvider>();
    return SafeArea(
      child: ListView(
        key: ValueKey(historyStamp),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Row(
            children: [
              Expanded(child: Text(AppStrings.t(context, 'history'), style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: context.lumenAccent))),
              if (calc.history.isNotEmpty)
                TextButton(
                  onPressed: () {
                    SoundService.instance.tap();
                    calc.clearHistory();
                  },
                  child: Text(AppStrings.t(context, 'clearHistory'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: AppColors.muted(context))),
                ),
            ],
          ),
          if (calc.history.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Text(AppStrings.t(context, 'historyEmpty'), style: GoogleFonts.nunito(color: AppColors.muted(context))),
            )
          else
            for (final row in calc.history)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(18),
                  child: ListTile(
                    onTap: () {
                      SoundService.instance.tap();
                      calc.loadRecord(row);
                      AppTabs.goCalculator();
                    },
                    title: Text(row.expression, style: GoogleFonts.nunito(fontWeight: FontWeight.w700, color: AppColors.ink(context))),
                    subtitle: Text('= ${row.result}', style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: context.lumenAccent)),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
