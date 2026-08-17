import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/services/sound_service.dart';
import '../../models/app_theme_preset.dart';
import '../../providers/notes_provider.dart';
import '../../providers/shop_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/app_toast.dart';
import '../privacy_policy_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final notes = context.watch<NotesProvider>();
    final shop = context.watch<ShopProvider>();
    final ink = AppColors.ink(context);
    final accent = context.lumenAccent;
    final muted = AppColors.muted(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: FtrBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
            children: [
              Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.arrow_back_rounded, color: ink),
                  ),
                  Expanded(
                    child: Text(
                      AppStrings.t(context, 'settings'),
                      style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: accent, height: 1.05),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 22),
                child: Text(
                  AppStrings.t(context, 'statsNotes', {'n': '${notes.notesThisWeek}'}),
                  style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: muted),
                ),
              ),
              _SectionLabel(AppStrings.t(context, 'appearance')),
              _Group(
                children: [
                  _Row(
                    icon: Icons.palette_outlined,
                    title: AppStrings.t(context, 'currentLook'),
                    subtitle: _lookName(context, shop),
                  ),
                  if (!shop.isDefaultLook)
                    _Row(
                      icon: Icons.restart_alt_rounded,
                      title: AppStrings.t(context, 'resetDefault'),
                      subtitle: AppStrings.t(context, 'resetDefaultDesc'),
                      trailing: Icon(Icons.chevron_right_rounded, color: muted),
                      onTap: () async {
                        SoundService.instance.tap();
                        await shop.resetLookToDefault();
                        if (context.mounted) {
                          AppToast.show(context, title: AppStrings.t(context, 'lookResetDone'));
                        }
                      },
                    ),
                  _Row(
                    icon: Icons.dark_mode_outlined,
                    title: AppStrings.t(context, 'darkMode'),
                    trailing: _Switch(value: theme.isDarkMode, onChanged: (_) => theme.toggleTheme()),
                  ),
                  _Row(
                    icon: Icons.storefront_outlined,
                    title: AppStrings.t(context, 'shop'),
                    trailing: Icon(Icons.chevron_right_rounded, color: muted),
                    onTap: () {
                      SoundService.instance.tap();
                      Navigator.pop(context);
                      AppTabs.goShop();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _SectionLabel(AppStrings.t(context, 'about')),
              _Group(
                children: [
                  _Row(
                    icon: Icons.privacy_tip_outlined,
                    title: AppStrings.t(context, 'privacyPolicy'),
                    trailing: Icon(Icons.chevron_right_rounded, color: muted),
                    onTap: () {
                      SoundService.instance.tap();
                      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyScreen()));
                    },
                  ),
                  _Row(
                    icon: Icons.info_outline_rounded,
                    title: AppStrings.t(context, 'about'),
                    subtitle: AppStrings.t(context, 'version', {'v': '1.0.1'}),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _lookName(BuildContext context, ShopProvider shop) {
    final themeKey = switch (shop.activeThemeId) {
      'theme_emerald' => 'shopThemeEmerald',
      'theme_gold' => 'shopThemeGold',
      'theme_midnight' => 'shopThemeMidnight',
      _ => 'shopThemeDefault',
    };
    return AppStrings.t(context, themeKey);
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: context.lumenAccent,
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card(context),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 56, color: AppColors.line(context)),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.ink(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: context.lumenAccent, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w800, color: ink)),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(subtitle!, style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted(context))),
                    ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _Switch({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final accent = context.lumenAccent;
    return Switch.adaptive(
      value: value,
      onChanged: onChanged,
      activeTrackColor: accent.withValues(alpha: 0.45),
      activeThumbColor: accent,
    );
  }
}
