import 'package:flutter_test/flutter_test.dart';

import 'package:calcflow/core/calc/calc_engine.dart';
import 'package:calcflow/core/calc/calc_pad.dart';

void main() {
  test('PEMDAS for the home expression', () {
    final r = CalcEngine.eval('1,250 + 320 × 2 − 50');
    expect(r.ok, isTrue);
    expect(r.value, 1840);
    expect(CalcEngine.format(r.value), '1,840');
  });

  test('percentage of a sum', () {
    expect(CalcEngine.eval('50%').value, 0.5);
    expect(CalcEngine.eval('100 + 8%').value, closeTo(108, 1e-9));
    expect(CalcEngine.eval('19 × 2 + 8%').value, closeTo(41.04, 1e-9));
  });

  test('scientific', () {
    expect(CalcEngine.eval('sin(90)').value, closeTo(1, 1e-9));
    expect(CalcEngine.eval('2π').value, closeTo(2 * 3.141592653589793, 1e-9));
  });

  test('notepad mixes labels with math', () {
    final pad = CalcPad.evaluate(
      'Shop A\n'
      'USD 18 × 2 items + USD 4 (shipping)\n'
      'Shop B\n'
      '19 × 2 + 8%',
    );
    expect(pad.lines[0].memo, isTrue);
    expect(pad.lines[1].value, 40);
    expect(pad.lines[2].memo, isTrue);
    expect(pad.lines[3].value, closeTo(41.04, 1e-9));
    expect(pad.total, closeTo(81.04, 1e-9));
  });

  test('line refs and variables', () {
    final refs = CalcPad.evaluate('18 × 2 + 4\n\$1 + 10');
    expect(refs.lines[0].value, 40);
    expect(refs.lines[1].value, 50);

    final vars = CalcPad.evaluate('hourly = 15\nhourly × 8');
    expect(vars.lines[0].value, 15);
    expect(vars.lines[1].value, 120);
    expect(vars.total, 120);
  });
}
