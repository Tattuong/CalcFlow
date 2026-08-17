import 'calc_engine.dart';

class PadLine {
  final String text;
  final double? value;
  final String result;
  final bool memo;
  final bool includeInTotal;

  const PadLine({
    required this.text,
    required this.value,
    required this.result,
    required this.memo,
    this.includeInTotal = false,
  });
}

class PadEval {
  final List<PadLine> lines;
  final double? total;
  final String totalText;

  const PadEval({required this.lines, required this.total, required this.totalText});

  String get source => lines.map((l) => l.text).join('\n');

  String get export {
    final buf = StringBuffer();
    for (final line in lines) {
      if (line.memo || line.result.isEmpty) {
        buf.writeln(line.text);
      } else {
        buf.writeln('${line.text}  = ${line.result}');
      }
    }
    if (totalText.isNotEmpty) buf.writeln('Total  = $totalText');
    return buf.toString().trim();
  }
}

/// Notepad calculator: mix labels with math, live line results, \$1 refs, variables.
class CalcPad {
  CalcPad._();

  static final _assign = RegExp(r'^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.+)$');
  static final _ref = RegExp(r'[\$#](\d+)');

  static PadEval evaluate(String pad) {
    final rawLines = pad.split('\n');
    if (rawLines.isEmpty) rawLines.add('');
    final vars = <String, double>{};
    final values = <double?>[];
    final out = <PadLine>[];

    for (var i = 0; i < rawLines.length; i++) {
      final text = rawLines[i];
      final trimmed = text.trim();
      if (trimmed.isEmpty) {
        values.add(null);
        out.add(PadLine(text: text, value: null, result: '', memo: true));
        continue;
      }
      if (trimmed.toLowerCase() == 'subtotal') {
        var sub = 0.0;
        var any = false;
        for (var j = i - 1; j >= 0; j--) {
          if (rawLines[j].trim().toLowerCase() == 'subtotal') break;
          if (!out[j].includeInTotal) continue;
          final v = values[j];
          if (v == null) continue;
          sub += v;
          any = true;
        }
        values.add(any ? sub : null);
        out.add(PadLine(
          text: text,
          value: any ? sub : null,
          result: any ? CalcEngine.format(sub) : '',
          memo: !any,
          includeInTotal: false,
        ));
        continue;
      }

      String expr = trimmed;
      String? varName;
      final assign = _assign.firstMatch(trimmed);
      if (assign != null && !_isFn(assign.group(1)!)) {
        varName = assign.group(1)!;
        expr = assign.group(2)!;
      }

      expr = _stripComments(expr);
      expr = expr.replaceAllMapped(_ref, (m) {
        final idx = int.parse(m.group(1)!) - 1;
        if (idx < 0 || idx >= values.length || values[idx] == null) return '0';
        return values[idx]!.toString();
      });
      final names = vars.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
      for (final name in names) {
        expr = expr.replaceAllMapped(
          RegExp('\\b${RegExp.escape(name)}\\b', caseSensitive: false),
          (_) => vars[name]!.toString(),
        );
      }

      final result = CalcEngine.eval(expr, loose: true);
      if (!result.ok) {
        values.add(null);
        out.add(PadLine(text: text, value: null, result: '', memo: true));
        continue;
      }
      if (varName != null) vars[varName.toLowerCase()] = result.value;
      values.add(result.value);
      out.add(PadLine(
        text: text,
        value: result.value,
        result: CalcEngine.format(result.value),
        memo: false,
        includeInTotal: varName == null,
      ));
    }

    double? total;
    for (final line in out) {
      if (!line.includeInTotal || line.value == null) continue;
      total = (total ?? 0) + line.value!;
    }
    return PadEval(
      lines: out,
      total: total,
      totalText: total == null ? '' : CalcEngine.format(total),
    );
  }

  static bool _isFn(String name) => CalcEngine.isFunction(name.toLowerCase());

  static String _stripComments(String s) {
    final cut = s.indexOf('//');
    if (cut >= 0) s = s.substring(0, cut);
    return s.replaceAll(RegExp(r'\([^0-9$()+\-−×÷*/^%.,]*\)'), '');
  }
}
