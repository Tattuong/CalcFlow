import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/calc/calc_engine.dart';
import '../../core/calc/calc_tools.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/sound_service.dart';
import '../../models/app_theme_preset.dart';
import '../../providers/calc_provider.dart';
import '../../providers/notes_provider.dart';
import '../../providers/shop_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/coin_balance_chip.dart';
import '../home/settings_screen.dart';
import '../notes/note_editor_screen.dart';

class CalculatorScreen extends StatelessWidget {
  const CalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.select<CalcProvider, CalcMode>((c) => c.mode);
    final keypadOpen = context.select<CalcProvider, bool>((c) => c.keypadOpen);
    final calc = context.read<CalcProvider>();
    final ink = AppColors.ink(context);
    final accent = context.lumenAccent;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 8, 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.t(context, 'appName'),
                    style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: accent, height: 1.05),
                  ),
                ),
                const CoinBalanceChip(variant: CoinChipVariant.header),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: AppStrings.t(context, 'saveNote'),
                  onPressed: () => _save(context),
                  icon: Icon(Icons.save_outlined, color: ink),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    SoundService.instance.tap();
                    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
                  },
                  icon: Icon(Icons.more_vert_rounded, color: ink),
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (mode) {
              CalcMode.currency => const _CurrencyPane(),
              CalcMode.units => const _UnitsPane(),
              CalcMode.formula => const _FormulaPane(),
              _ => Column(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _PadPane(calc: calc, ink: ink, accent: accent),
                    ),
                    if (mode == CalcMode.scientific && keypadOpen)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _SciRow(onTap: (fn) {
                          SoundService.instance.tap();
                          calc.applyFunction(fn);
                        }),
                      ),
                    if (keypadOpen)
                      Expanded(
                        flex: 3,
                        child: RepaintBoundary(
                          child: _Keypad(
                            onKey: (k) {
                              SoundService.instance.tap();
                              FocusManager.instance.primaryFocus?.unfocus();
                              calc.input(k);
                            },
                            onClearAll: () {
                              SoundService.instance.tap();
                              FocusManager.instance.primaryFocus?.unfocus();
                              calc.loadPad('');
                            },
                          ),
                        ),
                      ),
                  ],
                ),
            },
          ),
          _ModeBar(
            mode: mode,
            keypadOpen: keypadOpen,
            onSelect: (mode) => _openMode(context, mode),
            onToggleKeypad: () => _toggleKeypad(context),
          ),
        ],
      ),
    );
  }

  static Future<void> _save(BuildContext context) async {
    final calc = context.read<CalcProvider>();
    final notes = context.read<NotesProvider>();
    final shop = context.read<ShopProvider>();
    SoundService.instance.tap();
    if (calc.canSave) {
      await notes.saveCalculation(
        expression: calc.pad.export,
        result: calc.preview.isEmpty ? calc.padText : calc.preview,
      );
      await calc.snapshotHistory();
      if (context.mounted) AppToast.show(context, title: AppStrings.t(context, 'noteSaved'));
      await shop.rewardForNoteSave();
    } else {
      final draft = notes.createDraft();
      await notes.upsert(draft);
      if (context.mounted) {
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => NoteEditorScreen(note: draft)));
      }
    }
  }

  static void _openMode(BuildContext context, CalcMode mode) {
    SoundService.instance.tap();
    context.read<CalcProvider>().setMode(mode);
  }

  static void _toggleKeypad(BuildContext context) {
    SoundService.instance.tap();
    FocusManager.instance.primaryFocus?.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');
    context.read<CalcProvider>().toggleKeypad();
  }
}

class _ModeBar extends StatelessWidget {
  final CalcMode mode;
  final bool keypadOpen;
  final ValueChanged<CalcMode> onSelect;
  final VoidCallback onToggleKeypad;

  const _ModeBar({required this.mode, required this.keypadOpen, required this.onSelect, required this.onToggleKeypad});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          _ModeIcon(icon: Icons.dialpad_outlined, selected: mode == CalcMode.basic, onTap: () => onSelect(CalcMode.basic)),
          _ModeIcon(icon: Icons.functions_rounded, selected: mode == CalcMode.scientific, onTap: () => onSelect(CalcMode.scientific)),
          _ModeIcon(icon: Icons.currency_exchange_rounded, selected: mode == CalcMode.currency, onTap: () => onSelect(CalcMode.currency)),
          _ModeIcon(icon: Icons.straighten_rounded, selected: mode == CalcMode.units, onTap: () => onSelect(CalcMode.units)),
          _ModeIcon(icon: Icons.percent_rounded, selected: mode == CalcMode.formula, onTap: () => onSelect(CalcMode.formula)),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggleKeypad,
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  keypadOpen ? Icons.keyboard_hide_outlined : Icons.keyboard_alt_outlined,
                  size: 22,
                  color: keypadOpen ? AppColors.muted(context) : context.lumenAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeIcon extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeIcon({required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = context.lumenAccent;
    final color = selected ? accent : AppColors.muted(context);
    return Expanded(
      child: Center(
        child: Material(
          color: selected ? accent.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, size: 22, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModeChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? context.lumenAccent : AppColors.card(context),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text(label, style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w800, color: selected ? context.lumenOnAccent : AppColors.ink(context))),
          ),
        ),
      ),
    );
  }
}

class _PadPane extends StatefulWidget {
  final CalcProvider calc;
  final Color ink;
  final Color accent;

  const _PadPane({required this.calc, required this.ink, required this.accent});

  @override
  State<_PadPane> createState() => _PadPaneState();
}

class _PadPaneState extends State<_PadPane> {
  final _ctrls = <TextEditingController>[];
  final _nodes = <FocusNode>[];

  @override
  void initState() {
    super.initState();
    widget.calc.addListener(_onCalc);
    _syncFromCalc();
  }

  @override
  void didUpdateWidget(covariant _PadPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.calc != widget.calc) {
      oldWidget.calc.removeListener(_onCalc);
      widget.calc.addListener(_onCalc);
      _syncFromCalc();
    }
  }

  void _onCalc() {
    if (!mounted) return;
    final prev = _ctrls.length;
    _syncFromCalc();
    if (_ctrls.length != prev) setState(() {});
  }

  @override
  void dispose() {
    widget.calc.removeListener(_onCalc);
    for (final c in _ctrls) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _ensure(int count) {
    while (_ctrls.length > count) {
      _ctrls.removeLast().dispose();
      _nodes.removeLast().dispose();
    }
    while (_ctrls.length < count) {
      final i = _ctrls.length;
      _ctrls.add(TextEditingController());
      _nodes.add(FocusNode());
      _nodes[i].addListener(() {
        if (_nodes[i].hasFocus) widget.calc.setActive(i);
      });
    }
  }

  void _syncFromCalc() {
    final lines = widget.calc.lines;
    _ensure(lines.length);
    for (var i = 0; i < lines.length; i++) {
      if (_ctrls[i].text != lines[i]) {
        _ctrls[i].value = TextEditingValue(
          text: lines[i],
          selection: TextSelection.collapsed(offset: lines[i].length),
        );
      }
    }
  }

  void _focusActive() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final i = widget.calc.active;
      if (i >= 0 && i < _nodes.length) _nodes[i].requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final calc = widget.calc;
    final ink = widget.ink;
    final accent = widget.accent;

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
            itemCount: calc.lines.length,
            itemBuilder: (_, i) => _PadRow(
              index: i,
              calc: calc,
              controller: _ctrls[i],
              focusNode: _nodes[i],
              ink: ink,
              accent: accent,
              onSubmitted: _focusActive,
            ),
          ),
        ),
        ListenableBuilder(
          listenable: calc,
          builder: (context, _) {
            final total = calc.pad.totalText;
            return Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 16, 8),
              child: Row(
                children: [
                  Text(AppStrings.t(context, 'padTotal'), style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.muted(context))),
                  const Spacer(),
                  Text(total.isEmpty ? '—' : total, style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w800, color: ink)),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _PadRow extends StatelessWidget {
  final int index;
  final CalcProvider calc;
  final TextEditingController controller;
  final FocusNode focusNode;
  final Color ink;
  final Color accent;
  final VoidCallback onSubmitted;

  const _PadRow({
    required this.index,
    required this.calc,
    required this.controller,
    required this.focusNode,
    required this.ink,
    required this.accent,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          InkWell(
            onTap: () {
              SoundService.instance.tap();
              calc.insertRef(index + 1);
              onSubmitted();
            },
            child: SizedBox(
              width: 32,
              child: ListenableBuilder(
                listenable: calc,
                builder: (context, _) {
                  final focused = calc.active == index;
                  return Text(
                    '${index + 1}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: focused ? accent : AppColors.muted(context),
                    ),
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              style: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w600, color: ink, height: 1.2),
              cursorColor: accent,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: InputBorder.none,
                hintText: index == 0 ? AppStrings.t(context, 'padHint') : null,
                hintStyle: GoogleFonts.nunito(fontSize: 15, color: AppColors.muted(context), fontWeight: FontWeight.w500),
              ),
              textInputAction: TextInputAction.newline,
              onTap: () => calc.setActive(index),
              onChanged: (s) => calc.setLine(index, s),
              onSubmitted: (_) {
                calc.addLine();
                onSubmitted();
              },
            ),
          ),
          SizedBox(
            width: 88,
            child: ListenableBuilder(
              listenable: calc,
              builder: (context, _) {
                final lines = calc.pad.lines;
                final result = index < lines.length ? lines[index].result : '';
                return Text(
                  result,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w800, color: accent),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SciRow extends StatelessWidget {
  final ValueChanged<String> onTap;
  const _SciRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    const keys = ['sin', 'cos', 'tan', 'log', 'ln', '√', 'π', 'e', '^', '(', ')'];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
        scrollDirection: Axis.horizontal,
        itemCount: keys.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => _Key(label: keys[i], onTap: () => onTap(keys[i]), small: true, kind: _KeyKind.fn),
      ),
    );
  }
}

enum _KeyKind { num, fn, op, enter }

_KeyKind _kindFor(String k) {
  if (k == '⏎') return _KeyKind.enter;
  if (k == '÷' || k == '×' || k == '−' || k == '+') return _KeyKind.op;
  if (k == 'C' || k == '%' || k == '±' || k == '⌫') return _KeyKind.fn;
  return _KeyKind.num;
}

class _Keypad extends StatelessWidget {
  final ValueChanged<String> onKey;
  final VoidCallback? onClearAll;
  const _Keypad({required this.onKey, this.onClearAll});

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['C', '%', '±', '÷'],
      ['7', '8', '9', '×'],
      ['4', '5', '6', '−'],
      ['1', '2', '3', '+'],
      ['⌫', '0', '.', '⏎'],
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Column(
        children: [
          for (final row in rows)
            Expanded(
              child: Row(
                children: [
                  for (final k in row)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: _Key(
                          label: k,
                          kind: _kindFor(k),
                          onTap: () => onKey(k),
                          onLongPress: k == 'C' ? onClearAll : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool small;
  final _KeyKind kind;
  const _Key({
    required this.label,
    required this.onTap,
    this.onLongPress,
    this.small = false,
    this.kind = _KeyKind.num,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.lumenAccent;
    final ftr = context.ftrTheme;
    final premium = ftr.isPremium;
    final Color bg;
    final Color fg;
    switch (kind) {
      case _KeyKind.enter:
        bg = accent;
        fg = context.lumenOnAccent;
      case _KeyKind.op:
        bg = Color.lerp(const Color(0xFF1A1A22), accent, premium ? 0.45 : 0.22)!;
        fg = premium ? ftr.primaryLight : AppColors.primaryLight;
      case _KeyKind.fn:
        bg = const Color(0xFF1C1C22);
        fg = AppColors.textSecondary;
      case _KeyKind.num:
        bg = Color.lerp(const Color(0xFF2C2C34), accent, premium ? 0.14 : 0)!;
        fg = AppColors.ink(context);
    }
    final r = small ? 12.0 : 16.0;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(r),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(r),
        child: SizedBox(
          width: small ? 54 : null,
          height: small ? 36 : null,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: GoogleFonts.nunito(fontSize: small ? 14 : 22, fontWeight: FontWeight.w800, color: fg)),
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrencyPane extends StatefulWidget {
  const _CurrencyPane();
  @override
  State<_CurrencyPane> createState() => _CurrencyPaneState();
}

class _CurrencyPaneState extends State<_CurrencyPane> {
  var _from = 'USD';
  var _to = 'VND';
  var _amount = '100';

  @override
  Widget build(BuildContext context) {
    final v = double.tryParse(_amount.replaceAll(',', '')) ?? 0;
    final out = CurrencyCatalog.convert(amount: v, from: _from, to: _to);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink(context)),
          decoration: InputDecoration(hintText: '0', filled: true, fillColor: AppColors.card(context), border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
          onChanged: (s) => setState(() => _amount = s),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _Drop(value: _from, items: CurrencyCatalog.codes, onChanged: (v) => setState(() => _from = v))),
            IconButton(onPressed: () => setState(() { final a = _from; _from = _to; _to = a; }), icon: Icon(Icons.swap_horiz, color: context.lumenAccent)),
            Expanded(child: _Drop(value: _to, items: CurrencyCatalog.codes, onChanged: (v) => setState(() => _to = v))),
          ],
        ),
        const SizedBox(height: 18),
        Text(CalcEngine.format(out), style: GoogleFonts.nunito(fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.ink(context))),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            SoundService.instance.tap();
            await context.read<NotesProvider>().saveCalculation(
                  expression: '$_amount $_from → $_to',
                  result: '${CalcEngine.format(out)} $_to',
                );
            if (context.mounted) AppToast.show(context, title: AppStrings.t(context, 'noteSaved'));
            await context.read<ShopProvider>().rewardForNoteSave();
          },
          child: Text(AppStrings.t(context, 'saveConversion')),
        ),
      ],
    );
  }
}

class _UnitsPane extends StatefulWidget {
  const _UnitsPane();
  @override
  State<_UnitsPane> createState() => _UnitsPaneState();
}

class _UnitsPaneState extends State<_UnitsPane> {
  var _kind = 'length';
  var _from = 'km';
  var _to = 'mi';
  var _amount = '5';

  Map<String, double> get _table => _kind == 'weight' ? UnitTools.weight : UnitTools.length;

  @override
  Widget build(BuildContext context) {
    final v = double.tryParse(_amount.replaceAll(',', '')) ?? 0;
    final out = _kind == 'temp'
        ? UnitTools.temperature(v, _from, _to)
        : UnitTools.factorConvert(_table, v, _from, _to);
    final keys = _kind == 'temp' ? const ['C', 'F', 'K'] : _table.keys.toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final k in ['length', 'weight', 'temp'])
              _ModeChip(label: k, selected: _kind == k, onTap: () => setState(() {
                _kind = k;
                if (k == 'length') { _from = 'km'; _to = 'mi'; }
                if (k == 'weight') { _from = 'kg'; _to = 'lb'; }
                if (k == 'temp') { _from = 'C'; _to = 'F'; }
              })),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink(context)),
          decoration: InputDecoration(hintText: '0', filled: true, fillColor: AppColors.card(context), border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
          onChanged: (s) => setState(() => _amount = s),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _Drop(value: _from, items: keys, onChanged: (v) => setState(() => _from = v))),
            const SizedBox(width: 8),
            Expanded(child: _Drop(value: _to, items: keys, onChanged: (v) => setState(() => _to = v))),
          ],
        ),
        const SizedBox(height: 18),
        Text(CalcEngine.format(out), style: GoogleFonts.nunito(fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.ink(context))),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            SoundService.instance.tap();
            await context.read<NotesProvider>().saveCalculation(
                  expression: '$_amount $_from → $_to',
                  result: '${CalcEngine.format(out)} $_to',
                );
            if (context.mounted) AppToast.show(context, title: AppStrings.t(context, 'noteSaved'));
            await context.read<ShopProvider>().rewardForNoteSave();
          },
          child: Text(AppStrings.t(context, 'saveConversion')),
        ),
      ],
    );
  }
}

class _FormulaPane extends StatelessWidget {
  const _FormulaPane();

  @override
  Widget build(BuildContext context) {
    final calc = context.watch<CalcProvider>();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(calc.preview.isEmpty ? '0' : calc.preview, style: GoogleFonts.nunito(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.ink(context))),
        const SizedBox(height: 12),
        for (final (name, tpl) in FormulaPack.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: AppColors.card(context),
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                title: Text(name, style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: AppColors.ink(context))),
                subtitle: Text(tpl, style: GoogleFonts.nunito(color: AppColors.muted(context))),
                onTap: () {
                  SoundService.instance.tap();
                  calc.applyFormula(tpl);
                  calc.setMode(CalcMode.basic);
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _Drop extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;
  const _Drop({required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: AppColors.card(context), borderRadius: BorderRadius.circular(16)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          dropdownColor: AppColors.card(context),
          items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))],
          onChanged: (v) { if (v != null) onChanged(v); },
        ),
      ),
    );
  }
}
