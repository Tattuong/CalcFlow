import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../models/app_theme_preset.dart';
import '../../models/shop_item.dart';
import '../../providers/shop_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/coin_balance_chip.dart';
import '../../widgets/coin_purchase_sheet.dart';

enum ShopRewardsTab { themes, backgrounds, skins, features }

class ShopScreen extends StatefulWidget {
  final ShopRewardsTab? initialTab;

  const ShopScreen({super.key, this.initialTab});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late ShopRewardsTab _tab;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab ??
        (AppTabs.shopFeatures.value ? ShopRewardsTab.features : ShopRewardsTab.themes);
    AppTabs.shopFeatures.addListener(_onShopTab);
  }

  void _onShopTab() {
    if (!mounted || !AppTabs.shopFeatures.value) return;
    setState(() => _tab = ShopRewardsTab.features);
  }

  @override
  void dispose() {
    AppTabs.shopFeatures.removeListener(_onShopTab);
    super.dispose();
  }

  List<ShopItem> get _items {
    return ShopCatalog.items.where((item) {
      return switch (_tab) {
        ShopRewardsTab.themes => item.category == ShopItemCategory.themes,
        ShopRewardsTab.backgrounds => item.category == ShopItemCategory.backgrounds,
        ShopRewardsTab.skins => item.category == ShopItemCategory.skins,
        ShopRewardsTab.features =>
          item.category == ShopItemCategory.features || item.category == ShopItemCategory.premium,
      };
    }).toList();
  }

  String get _tabTitle {
    return switch (_tab) {
      ShopRewardsTab.themes => AppStrings.t(context, 'shopMenuThemes'),
      ShopRewardsTab.backgrounds => AppStrings.t(context, 'shopMenuBackgrounds'),
      ShopRewardsTab.skins => AppStrings.t(context, 'shopMenuSkins'),
      ShopRewardsTab.features => AppStrings.t(context, 'shopMenuFeatures'),
    };
  }

  bool _canResetTab(ShopProvider shop) {
    return switch (_tab) {
      ShopRewardsTab.themes => shop.activeThemeId != ShopCatalog.defaultThemeId,
      ShopRewardsTab.backgrounds => shop.activeBackgroundId != ShopCatalog.defaultBackgroundId,
      ShopRewardsTab.skins => shop.activeSkinId != ShopCatalog.defaultSkinId,
      ShopRewardsTab.features => false,
    };
  }

  Future<void> _resetTab(BuildContext context, ShopProvider shop) async {
    switch (_tab) {
      case ShopRewardsTab.themes:
        await shop.resetThemeToDefault();
      case ShopRewardsTab.backgrounds:
        await shop.resetBackgroundToDefault();
      case ShopRewardsTab.skins:
        await shop.resetSkinToDefault();
      case ShopRewardsTab.features:
        return;
    }
    if (context.mounted) AppToast.show(context, title: AppStrings.t(context, 'lookResetDone'));
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    final items = _items;

    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppStrings.t(context, 'shop'),
                        style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: context.lumenAccent),
                      ),
                    ),
                    CoinBalanceChip(onTap: () => CoinPurchaseSheet.show(context)),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: _TodayPaper(),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _ShopTab(
                        label: AppStrings.t(context, 'shopMenuThemes'),
                        selected: _tab == ShopRewardsTab.themes,
                        onTap: () => setState(() => _tab = ShopRewardsTab.themes),
                      ),
                      const SizedBox(width: 8),
                      _ShopTab(
                        label: AppStrings.t(context, 'shopMenuBackgrounds'),
                        selected: _tab == ShopRewardsTab.backgrounds,
                        onTap: () => setState(() => _tab = ShopRewardsTab.backgrounds),
                      ),
                      const SizedBox(width: 8),
                      _ShopTab(
                        label: AppStrings.t(context, 'shopMenuSkins'),
                        selected: _tab == ShopRewardsTab.skins,
                        onTap: () => setState(() => _tab = ShopRewardsTab.skins),
                      ),
                      const SizedBox(width: 8),
                      _ShopTab(
                        label: AppStrings.t(context, 'shopMenuFeatures'),
                        selected: _tab == ShopRewardsTab.features,
                        onTap: () => setState(() => _tab = ShopRewardsTab.features),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _tabTitle,
                        style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w800, color: context.lumenAccent, letterSpacing: 0.4),
                      ),
                    ),
                    if (_canResetTab(shop))
                      TextButton(
                        onPressed: () => _resetTab(context, shop),
                        child: Text(AppStrings.t(context, 'useDefault'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.95,
                ),
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _DeskPaper(
                    item: items[i],
                    shop: shop,
                    paper: _deskPaper(i),
                  ),
                  childCount: items.length,
                ),
              ),
            ),
            if (!shop.isBillingDisabled)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                  child: TextButton(
                    onPressed: shop.restorePurchases,
                    style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
                    child: Text(AppStrings.t(context, 'restorePurchases'), style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ShopTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ShopTab({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? context.lumenAccent : AppColors.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? context.lumenAccent : AppColors.line(context)),
        ),
        child: Text(
          label,
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w800,
            color: selected ? context.lumenOnAccent : AppColors.ink(context),
          ),
        ),
      ),
    );
  }
}

class _TodayPaper extends StatefulWidget {
  const _TodayPaper();

  @override
  State<_TodayPaper> createState() => _TodayPaperState();
}

class _TodayPaperState extends State<_TodayPaper> {
  bool _dailyClaimed = false;
  bool _spinUsed = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final shop = context.read<ShopProvider>();
    final daily = await shop.hasClaimedDailyToday();
    final spin = await shop.hasSpunToday();
    if (!mounted) return;
    setState(() {
      _dailyClaimed = daily;
      _spinUsed = spin;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return LumenPaper(
      fill: AppColors.papers[0],
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.t(context, 'shopToday'), style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink(context))),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Pill(
                  label: _dailyClaimed ? AppStrings.t(context, 'dailyClaimed') : AppStrings.t(context, 'claimDaily'),
                  dim: _dailyClaimed,
                  onTap: _dailyClaimed
                      ? null
                      : () async {
                          await shop.claimDailyReward();
                          if (context.mounted) _refresh();
                        },
                ),
                _Pill(
                  label: _spinUsed ? AppStrings.t(context, 'dailyClaimed') : AppStrings.t(context, 'spinNow'),
                  dim: _spinUsed,
                  onTap: _spinUsed
                      ? null
                      : () async {
                          await shop.spinDailyWheel();
                          if (context.mounted) _refresh();
                        },
                ),
                if (!shop.isBillingDisabled)
                  _Pill(
                    label: AppStrings.t(context, 'shopPacks'),
                    dim: false,
                    onTap: () => CoinPurchaseSheet.show(context),
                  ),
              ],
            ),
          ],
        ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final bool dim;
  final VoidCallback? onTap;

  const _Pill({required this.label, required this.dim, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: dim ? 0.5 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: AppColors.card(context), borderRadius: BorderRadius.circular(20)),
          child: Text(label, style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: AppColors.ink(context), fontSize: 12)),
        ),
      ),
    );
  }
}

const _deskPapers = [
  Color(0xFF2C2C2E),
  Color(0xFF242436),
  Color(0xFF1E2A32),
  Color(0xFF2A2438),
  Color(0xFF22222A),
  Color(0xFF1C1C1E),
  Color(0xFF2A2830),
  Color(0xFF1E2430),
  Color(0xFF2A2030),
  Color(0xFF202828),
  Color(0xFF24242C),
  Color(0xFF1C1C24),
];

Color _deskPaper(int index) => _deskPapers[index % _deskPapers.length];

class _DeskPaper extends StatelessWidget {
  final ShopItem item;
  final ShopProvider shop;
  final Color paper;

  const _DeskPaper({required this.item, required this.shop, required this.paper});

  @override
  Widget build(BuildContext context) {
    final owned = shop.ownsItem(item.id);
    final active = _ShopActions.isActive(shop, item);

    return SizedBox.expand(
      child: LumenPaper(
        fill: paper,
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
        onTap: owned && _ShopActions.canApply(item) && !active ? () => _ShopActions.apply(context, shop, item) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.t(context, item.nameKey),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink(context), height: 1.2),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                AppStrings.t(context, item.descKey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(fontSize: 13, height: 1.35, fontWeight: FontWeight.w500, color: AppColors.muted(context)),
              ),
            ),
            _Seal(item: item, shop: shop, owned: owned, active: active),
          ],
        ),
      ),
    );
  }
}

class _Seal extends StatelessWidget {
  final ShopItem item;
  final ShopProvider shop;
  final bool owned;
  final bool active;

  const _Seal({required this.item, required this.shop, required this.owned, required this.active});

  @override
  Widget build(BuildContext context) {
    final label = !owned
        ? '${item.price}'
        : active
            ? AppStrings.t(context, 'active')
            : _ShopActions.canApply(item)
                ? AppStrings.t(context, 'apply')
                : AppStrings.t(context, 'unlocked');

    return GestureDetector(
      onTap: shop.isPurchasing
          ? null
          : () {
              if (!owned) {
                _ShopActions.buy(context, shop, item);
              } else if (_ShopActions.canApply(item) && !active) {
                _ShopActions.apply(context, shop, item);
              }
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: owned ? context.lumenAccent.withValues(alpha: 0.22) : AppColors.card(context),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: AppColors.ink(context), fontSize: 12)),
      ),
    );
  }
}

class _ShopActions {
  static bool isActive(ShopProvider shop, ShopItem item) {
    return switch (item.type) {
      ShopItemType.theme => shop.activeThemeId == item.id,
      ShopItemType.background => shop.activeBackgroundId == item.id,
      ShopItemType.skin => shop.activeSkinId == item.id,
      _ => false,
    };
  }

  static bool canApply(ShopItem item) =>
      item.type == ShopItemType.theme || item.type == ShopItemType.background || item.type == ShopItemType.skin;

  static Future<void> apply(BuildContext context, ShopProvider shop, ShopItem item) async {
    switch (item.type) {
      case ShopItemType.theme:
        await shop.selectTheme(item.id);
      case ShopItemType.background:
        await shop.selectBackground(item.id);
      case ShopItemType.skin:
        await shop.selectSkin(item.id);
      default:
        break;
    }
    if (context.mounted) AppToast.show(context, title: AppStrings.t(context, 'applied'));
  }

  static void buy(BuildContext context, ShopProvider shop, ShopItem item) {
    final result = shop.buyWithCoins(item.id);
    switch (result) {
      case ShopPurchaseResult.success:
        AppToast.show(context, title: AppStrings.t(context, item.type == ShopItemType.removeAds ? 'removeAdsUnlocked' : 'purchaseSuccess'));
      case ShopPurchaseResult.insufficientCoins:
        AppToast.show(context, title: AppStrings.t(context, 'insufficientCoins'));
        CoinPurchaseSheet.show(context);
      case ShopPurchaseResult.alreadyOwned:
        AppToast.show(context, title: AppStrings.t(context, 'alreadyOwned'));
      default:
        AppToast.show(context, title: AppStrings.t(context, 'purchaseFailed'));
    }
  }
}
