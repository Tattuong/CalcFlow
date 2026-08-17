class CurrencyCatalog {
  CurrencyCatalog._();

  static const codes = ['USD', 'EUR', 'GBP', 'JPY', 'VND', 'KRW', 'CNY'];

  /// Units per 1 USD.
  static const rates = {
    'USD': 1.0,
    'EUR': 0.92,
    'GBP': 0.79,
    'JPY': 149.0,
    'VND': 25400.0,
    'KRW': 1350.0,
    'CNY': 7.24,
  };

  static double convert({required double amount, required String from, required String to}) {
    final a = rates[from] ?? 1;
    final b = rates[to] ?? 1;
    return amount / a * b;
  }
}

class UnitTools {
  UnitTools._();

  static const length = {
    'km': 1000.0,
    'm': 1.0,
    'cm': 0.01,
    'mm': 0.001,
    'mi': 1609.344,
    'ft': 0.3048,
    'in': 0.0254,
  };

  static const weight = {
    'kg': 1.0,
    'g': 0.001,
    'lb': 0.45359237,
    'oz': 0.028349523125,
  };

  static double factorConvert(Map<String, double> table, double value, String from, String to) {
    return value * (table[from] ?? 1) / (table[to] ?? 1);
  }

  static double temperature(double value, String from, String to) {
    final c = switch (from) {
      'F' => (value - 32) * 5 / 9,
      'K' => value - 273.15,
      _ => value,
    };
    return switch (to) {
      'F' => c * 9 / 5 + 32,
      'K' => c + 273.15,
      _ => c,
    };
  }
}

class FormulaPack {
  FormulaPack._();

  static const items = [
    ('Tip 10%', 'x × 0.10'),
    ('Tip 15%', 'x × 0.15'),
    ('Tip 20%', 'x × 0.20'),
    ('VAT 8%', 'x × 1.08'),
    ('VAT 10%', 'x × 1.10'),
    ('Split 2', 'x ÷ 2'),
    ('Split 3', 'x ÷ 3'),
    ('Split 4', 'x ÷ 4'),
  ];
}
