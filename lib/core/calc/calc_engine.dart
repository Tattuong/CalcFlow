import 'dart:math' as math;

class CalcResult {
  final double value;
  final String error;

  const CalcResult(this.value, [this.error = '']);

  bool get ok => error.isEmpty && value.isFinite;
}

/// Expression calculator with operator precedence.
/// `1,250 + 320 × 2 − 50` → 1,840 (PEMDAS).
class CalcEngine {
  CalcEngine._();

  static final _number = RegExp(r'^[0-9.]+');
  static final _ident = RegExp(r'^[A-Za-zπe]+');

  static const _prec = {
    '+': 1,
    '−': 1,
    '-': 1,
    '×': 2,
    '*': 2,
    '÷': 2,
    '/': 2,
    '^': 3,
  };

  static const _rightAssoc = {'^'};

  static const _fn = {
    'sin', 'cos', 'tan', 'log', 'ln', '√', 'sqrt', 'abs',
  };

  static CalcResult eval(String raw, {bool loose = false}) {
    try {
      final tokens = _rewritePercent(tokenize(raw, loose: loose));
      if (tokens.isEmpty) return const CalcResult(0, 'Empty');
      final rpn = toRpn(tokens);
      final value = evalRpn(rpn);
      if (value.isNaN || value.isInfinite) {
        return const CalcResult(0, 'Invalid');
      }
      return CalcResult(value);
    } catch (e) {
      return CalcResult(0, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  static bool isFunction(String name) => _fn.contains(name.toLowerCase());

  static List<String> tokenize(String raw, {bool loose = false}) {
    var s = raw
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .replaceAll('×', '×')
        .replaceAll('÷', '÷')
        .replaceAll('−', '−')
        .replaceAll('π', 'pi');
    final out = <String>[];
    var i = 0;
    String? prev;
    while (i < s.length) {
      final ch = s[i];
      if (ch == ' ') {
        i++;
        continue;
      }
      if (ch == '(' || ch == ')') {
        out.add(ch);
        prev = ch;
        i++;
        continue;
      }
      if (ch == '%' ) {
        out.add('%');
        prev = '%';
        i++;
        continue;
      }
      if (ch == '√') {
        out.add('√');
        prev = '√';
        i++;
        continue;
      }
      if ('+-−×*÷/^'.contains(ch)) {
        final unary = ch == '-' || ch == '+' || ch == '−';
        final isUnary = unary && (prev == null || prev == '(' || _prec.containsKey(prev));
        if (isUnary && (ch == '-' || ch == '−')) {
          out.add('u-');
        } else if (!(isUnary && ch == '+')) {
          out.add(ch == '-' ? '−' : ch);
        }
        prev = out.last;
        i++;
        continue;
      }
      final rest = s.substring(i);
      final num = _number.matchAsPrefix(rest);
      if (num != null) {
        out.add(num.group(0)!);
        prev = out.last;
        i += num.group(0)!.length;
        continue;
      }
      final id = _ident.matchAsPrefix(rest);
      if (id != null) {
        var name = id.group(0)!.toLowerCase();
        if (name == 'pi') name = 'pi';
        if (_fn.contains(name) || name == 'pi' || name == 'e') {
          out.add(name);
          prev = name;
        } else if (!loose) {
          out.add(name);
          prev = name;
        }
        i += id.group(0)!.length;
        continue;
      }
      if (loose) {
        i++;
        continue;
      }
      throw Exception('Bad token at $ch');
    }
    return _implicitMul(out);
  }

  /// `100 + 8%` → 108. Standalone `50%` → 0.5.
  static List<String> _rewritePercent(List<String> tokens) {
    final out = <String>[];
    for (var i = 0; i < tokens.length; i++) {
      if (tokens[i] != '%') {
        out.add(tokens[i]);
        continue;
      }
      if (out.isEmpty) continue;
      if (!_isNumber(out.last) && out.last != ')' && out.last != 'pi' && out.last != 'e') {
        continue;
      }
      final b = out.removeLast();
      if (out.isNotEmpty && (out.last == '+' || out.last == '−' || out.last == '-')) {
        final op = out.removeLast();
        out.add('×');
        out.add('(');
        out.add('1');
        out.add(op == '+' ? '+' : '−');
        out.add('(');
        out.add(b);
        out.add('÷');
        out.add('100');
        out.add(')');
        out.add(')');
      } else {
        out
          ..add('(')
          ..add(b)
          ..add('÷')
          ..add('100')
          ..add(')');
      }
    }
    return out;
  }

  static List<String> _implicitMul(List<String> tokens) {
    if (tokens.length < 2) return tokens;
    final out = <String>[];
    for (final t in tokens) {
      if (out.isNotEmpty && _needsMul(out.last, t)) out.add('×');
      out.add(t);
    }
    return out;
  }

  static bool _needsMul(String a, String b) {
    final left = _isNumber(a) || a == 'pi' || a == 'e' || a == ')' || a == '%';
    final right = _isNumber(b) || b == 'pi' || b == 'e' || b == '(' || _fn.contains(b);
    return left && right;
  }

  static List<String> toRpn(List<String> tokens) {
    final out = <String>[];
    final ops = <String>[];
    for (final t in tokens) {
      if (_isNumber(t) || t == 'pi' || t == 'e') {
        out.add(t);
      } else if (_fn.contains(t) || t == 'u-') {
        ops.add(t);
      } else if (t == '%') {
        out.add('%');
      } else if (_prec.containsKey(t)) {
        while (ops.isNotEmpty && ops.last != '(') {
          final top = ops.last;
          if (_fn.contains(top) || top == 'u-') {
            out.add(ops.removeLast());
            continue;
          }
          final pTop = _prec[top] ?? 0;
          final pT = _prec[t] ?? 0;
          final right = _rightAssoc.contains(t);
          if ((!right && pTop >= pT) || (right && pTop > pT)) {
            out.add(ops.removeLast());
          } else {
            break;
          }
        }
        ops.add(t);
      } else if (t == '(') {
        ops.add(t);
      } else if (t == ')') {
        while (ops.isNotEmpty && ops.last != '(') {
          out.add(ops.removeLast());
        }
        if (ops.isEmpty) throw Exception('Mismatched (');
        ops.removeLast();
        if (ops.isNotEmpty && (_fn.contains(ops.last) || ops.last == 'u-')) {
          out.add(ops.removeLast());
        }
      } else {
        throw Exception('Unknown $t');
      }
    }
    while (ops.isNotEmpty) {
      final op = ops.removeLast();
      if (op == '(' || op == ')') throw Exception('Mismatched (');
      out.add(op);
    }
    return out;
  }

  static double evalRpn(List<String> rpn) {
    final st = <double>[];
    for (final t in rpn) {
      if (_isNumber(t)) {
        st.add(double.parse(t));
      } else if (t == 'pi') {
        st.add(math.pi);
      } else if (t == 'e') {
        st.add(math.e);
      } else if (t == '%') {
        if (st.isEmpty) throw Exception('Missing value');
        st.add(st.removeLast() / 100);
      } else if (t == 'u-') {
        if (st.isEmpty) throw Exception('Missing value');
        st.add(-st.removeLast());
      } else if (_fn.contains(t)) {
        if (st.isEmpty) throw Exception('Missing value');
        final x = st.removeLast();
        st.add(_applyFn(t, x));
      } else {
        if (st.length < 2) throw Exception('Missing value');
        final b = st.removeLast();
        final a = st.removeLast();
        st.add(_applyOp(t, a, b));
      }
    }
    if (st.length != 1) throw Exception('Incomplete');
    return st.single;
  }

  static double _applyOp(String op, double a, double b) {
    return switch (op) {
      '+' => a + b,
      '−' || '-' => a - b,
      '×' || '*' => a * b,
      '÷' || '/' => b == 0 ? double.nan : a / b,
      '^' => math.pow(a, b).toDouble(),
      _ => throw Exception('Unknown op'),
    };
  }

  static double _applyFn(String fn, double x) {
    return switch (fn) {
      'sin' => math.sin(x * math.pi / 180),
      'cos' => math.cos(x * math.pi / 180),
      'tan' => math.tan(x * math.pi / 180),
      'log' => math.log(x) / math.ln10,
      'ln' => math.log(x),
      '√' || 'sqrt' => math.sqrt(x),
      'abs' => x.abs(),
      _ => x,
    };
  }

  static bool _isNumber(String t) => double.tryParse(t) != null;

  static String format(double value, {int maxDecimals = 10}) {
    if (value.isNaN || value.isInfinite) return 'Error';
    if (value == 0) return '0';
    final abs = value.abs();
    if (abs >= 1e10 || (abs < 1e-6 && abs > 0)) {
      return value.toStringAsExponential(6);
    }
    var text = value.toStringAsFixed(maxDecimals);
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '');
      if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    }
    final neg = text.startsWith('-');
    if (neg) text = text.substring(1);
    final parts = text.split('.');
    final whole = parts[0].replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
    final out = parts.length > 1 ? '$whole.${parts[1]}' : whole;
    return neg ? '-$out' : out;
  }

  static String pretty(String expr) {
    return expr.replaceAllMapped(RegExp(r'(?<![\d.])\d+'), (m) {
      final n = m.group(0)!;
      if (n.length < 4) return n;
      return n.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (x) => '${x[1]},');
    });
  }
}
