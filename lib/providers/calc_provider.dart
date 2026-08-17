import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/calc/calc_pad.dart';
import '../core/services/storage_service.dart';

enum CalcMode { basic, scientific, currency, units, formula }

class CalcRecord {
  final String expression;
  final String result;
  final int atMs;

  const CalcRecord({required this.expression, required this.result, required this.atMs});

  Map<String, dynamic> toJson() => {'e': expression, 'r': result, 't': atMs};

  factory CalcRecord.fromJson(Map<String, dynamic> json) => CalcRecord(
        expression: json['e']?.toString() ?? '',
        result: json['r']?.toString() ?? '',
        atMs: json['t'] is int ? json['t'] as int : int.tryParse('${json['t']}') ?? 0,
      );
}

class CalcProvider extends ChangeNotifier {
  static const _histKey = 'cfl_calc_history';
  static const _onboardKey = 'cfl_onboarding_done';
  static const _padKey = 'cfl_calc_pad';
  static const _activeKey = 'cfl_calc_active';

  var _lines = <String>[''];
  var _active = 0;
  PadEval _eval = const PadEval(lines: [PadLine(text: '', value: null, result: '', memo: true)], total: null, totalText: '');
  var _mode = CalcMode.basic;
  var _keypadOpen = true;
  var _onboardingComplete = false;
  List<CalcRecord> _history = [];
  var _initialized = false;
  Timer? _saveTimer;

  List<String> get lines => List.unmodifiable(_lines);
  int get active => _active.clamp(0, _lines.isEmpty ? 0 : _lines.length - 1);
  PadEval get pad => _eval;
  String get padText => _lines.join('\n');
  String get expression => padText;
  String get preview => _eval.totalText;
  String get error => '';
  CalcMode get mode => _mode;
  bool get keypadOpen => _keypadOpen;
  bool get onboardingComplete => _onboardingComplete;
  List<CalcRecord> get history => List.unmodifiable(_history);
  bool get canSave => _eval.lines.any((l) => l.result.isNotEmpty) || padText.trim().isNotEmpty;

  Future<void> init() async {
    if (_initialized) return;
    _onboardingComplete = await StorageService.instance.getBool(_onboardKey) ?? false;
    final savedPad = await StorageService.instance.getString(_padKey);
    if (savedPad != null && savedPad.isNotEmpty) {
      _lines = savedPad.split('\n');
      if (_lines.isEmpty) _lines = [''];
    }
    _active = await StorageService.instance.getInt(_activeKey) ?? 0;
    final raw = await StorageService.instance.getStringList(_histKey) ?? [];
    _history = raw.map((s) {
      try {
        return CalcRecord.fromJson(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<CalcRecord>().toList();
    _recompute();
    _initialized = true;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _onboardingComplete = true;
    await StorageService.instance.saveBool(_onboardKey, true);
    notifyListeners();
  }

  void setMode(CalcMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
  }

  void toggleKeypad() {
    _keypadOpen = !_keypadOpen;
    notifyListeners();
  }

  void setActive(int index) {
    if (_lines.isEmpty) return;
    final next = index.clamp(0, _lines.length - 1);
    if (_active == next) return;
    _active = next;
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 450), _flushPad);
  }

  void setLine(int index, String text) {
    if (index < 0) return;
    if (text.contains('\n')) {
      final parts = text.split('\n');
      if (index >= _lines.length) _lines.add('');
      _lines[index] = parts.first;
      _lines.insertAll(index + 1, parts.skip(1));
      _active = index + parts.length - 1;
    } else {
      while (index >= _lines.length) {
        _lines.add('');
      }
      _lines[index] = text;
      _active = index;
    }
    _persistPad();
  }

  void input(String token) {
    _active = active;
    if (token == 'C') {
      if (_lines[_active].isEmpty) {
        _lines = [''];
        _active = 0;
      } else {
        _lines[_active] = '';
      }
      _persistPad();
      return;
    }
    if (token == '⌫') {
      final s = _lines[_active];
      if (s.isEmpty) {
        if (_lines.length > 1) {
          _lines.removeAt(_active);
          _active = (_active - 1).clamp(0, _lines.length - 1);
        }
      } else {
        _lines[_active] = s.substring(0, s.length - 1);
      }
      _persistPad();
      return;
    }
    if (token == '⏎' || token == '=') {
      if (token == '=' && _eval.lines[_active].result.isNotEmpty) {
        insertRef(_active + 1);
        return;
      }
      addLine();
      return;
    }
    if (token == '±') {
      _toggleSign();
      return;
    }
    final cur = _lines[_active];
    final spaced = _needsSpace(token);
    if (cur.isEmpty) {
      _lines[_active] = token;
    } else if (spaced) {
      _lines[_active] = '${cur.trimRight()} $token ';
    } else {
      _lines[_active] = '$cur$token';
    }
    _persistPad();
  }

  void applyFunction(String fn) {
    if (fn == '(' || fn == ')' || fn == '^' || fn == 'π' || fn == 'e') {
      input(fn);
      return;
    }
    _active = active;
    final cur = _lines[_active].trim();
    _lines[_active] = cur.isEmpty ? '$fn(' : '$fn($cur)';
    _persistPad();
  }

  void applyFormula(String template) {
    _active = active;
    final current = _eval.lines[_active].result.replaceAll(',', '');
    final x = current.isNotEmpty ? current : _lastNumber();
    if (x.isEmpty) return;
    _lines[_active] = template.replaceAll('x', x);
    _persistPad();
  }

  void addLine() {
    _active = active + 1;
    if (_active > _lines.length) _active = _lines.length;
    _lines.insert(_active, '');
    _persistPad();
  }

  void insertRef(int lineNo) {
    if (lineNo < 1 || lineNo > _lines.length) return;
    _active = active;
    final cur = _lines[_active];
    final token = '\$$lineNo';
    _lines[_active] = cur.trim().isEmpty ? token : '${cur.trimRight()} $token ';
    _persistPad();
  }

  void loadRecord(CalcRecord record) {
    _lines = record.expression.split('\n');
    if (_lines.isEmpty) _lines = [''];
    _active = 0;
    _mode = CalcMode.basic;
    _persistPad();
  }

  void loadPad(String text) {
    _lines = text.split('\n');
    if (_lines.isEmpty) _lines = [''];
    _active = 0;
    _persistPad();
  }

  Future<void> snapshotHistory() async {
    if (_eval.totalText.isEmpty) return;
    final record = CalcRecord(
      expression: padText,
      result: _eval.totalText,
      atMs: DateTime.now().millisecondsSinceEpoch,
    );
    _history.removeWhere((h) => h.expression == record.expression && h.result == record.result);
    _history.insert(0, record);
    if (_history.length > 80) _history = _history.sublist(0, 80);
    _flushPad();
    await StorageService.instance.saveStringList(_histKey, _history.map((h) => jsonEncode(h.toJson())).toList());
    notifyListeners();
  }

  Future<void> clearHistory() async {
    _history = [];
    await StorageService.instance.saveStringList(_histKey, []);
    notifyListeners();
  }

  void _toggleSign() {
    _active = active;
    final s = _lines[_active];
    if (s.trim().isEmpty) {
      _lines[_active] = '−';
      _persistPad();
      return;
    }
    final parts = s.trimRight().split(' ');
    var last = parts.last;
    if (last.startsWith('−') || last.startsWith('-')) {
      last = last.substring(1);
    } else {
      last = '−$last';
    }
    parts[parts.length - 1] = last;
    _lines[_active] = parts.join(' ');
    _persistPad();
  }

  void _persistPad() {
    if (_lines.isEmpty) _lines = [''];
    _active = _active.clamp(0, _lines.length - 1);
    _recompute();
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 450), _flushPad);
  }

  void _flushPad() {
    StorageService.instance.saveString(_padKey, padText);
    StorageService.instance.saveInt(_activeKey, _active);
  }

  void _recompute() {
    _eval = CalcPad.evaluate(padText);
  }

  bool _needsSpace(String token) =>
      token == '+' || token == '−' || token == '-' || token == '×' || token == '÷' || token == '^';

  String _lastNumber() {
    final parts = _lines[active].trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? '' : parts.last.replaceAll(',', '');
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _flushPad();
    super.dispose();
  }
}
