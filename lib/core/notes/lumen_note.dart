import 'package:flutter/material.dart';

import '../../models/note.dart';

class CheckLine {
  final bool checked;
  final String text;
  const CheckLine(this.checked, this.text);
}

class LumenNote {
  LumenNote._();

  static String dayKey([DateTime? at]) {
    final d = at ?? DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static String todayTitle(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.day}';
  }

  static String promptForHour(int hour) {
    if (hour < 12) return 'What needs light today?';
    if (hour < 18) return 'What is still open?';
    return 'What can rest?';
  }

  static double warmth(Note note, [DateTime? now]) {
    if (note.kind == NoteKind.today || note.pinned) return 1;
    final hours = (now ?? DateTime.now()).difference(note.updatedAt).inHours;
    if (hours < 6) return 1;
    if (hours < 24) return 0.78;
    if (hours < 72) return 0.55;
    return 0.38;
  }

  static String warmthLabel(double w) {
    if (w >= 0.95) return 'Still warm';
    if (w >= 0.7) return 'Cooling';
    if (w >= 0.5) return 'Settling';
    return 'Quiet';
  }

  static Color wash(Color paper, double warmth) {
    return Color.lerp(const Color(0xFFEFE8DE), paper, 0.35 + warmth * 0.65) ?? paper;
  }

  static bool isCheckLine(String line) =>
      line.trimLeft().startsWith('- [ ]') || line.trimLeft().startsWith('- [x]') || line.trimLeft().startsWith('- [X]');

  static List<CheckLine> checks(String body) {
    return body.split('\n').where((l) => isCheckLine(l)).map((l) {
      final t = l.trimLeft();
      final done = t.startsWith('- [x]') || t.startsWith('- [X]');
      return CheckLine(done, t.replaceFirst(RegExp(r'^- \[[ xX]\]\s*'), ''));
    }).toList();
  }

  static String toggleLine(String body, int checkIndex) {
    final lines = body.split('\n');
    var seen = 0;
    for (var i = 0; i < lines.length; i++) {
      if (!isCheckLine(lines[i])) continue;
      if (seen == checkIndex) {
        final t = lines[i];
        if (t.contains('- [ ]')) {
          lines[i] = t.replaceFirst('- [ ]', '- [x]');
        } else {
          lines[i] = t.replaceFirst(RegExp(r'- \[[xX]\]'), '- [ ]');
        }
        break;
      }
      seen++;
    }
    return lines.join('\n');
  }

  static String asList(String body) {
    if (body.trim().isEmpty) return '- [ ] ';
    return body.split('\n').map((l) {
      if (l.trim().isEmpty) return l;
      if (isCheckLine(l)) return l;
      return '- [ ] ${l.trimLeft()}';
    }).join('\n');
  }

  static String addCheck(String body) {
    final trimmed = body.trimRight();
    if (trimmed.isEmpty) return '- [ ] ';
    return '$trimmed\n- [ ] ';
  }

  static ({int done, int total}) progress(String body) {
    final items = checks(body);
    return (done: items.where((c) => c.checked).length, total: items.length);
  }
}

class NoteMood {
  final String id;
  final String label;
  final Color tint;
  final IconData icon;

  const NoteMood(this.id, this.label, this.tint, this.icon);

  static const none = NoteMood('none', 'Plain', Color(0x00000000), Icons.circle_outlined);
  static const calm = NoteMood('calm', 'Calm', Color(0xFFC8F0D8), Icons.spa_outlined);
  static const fire = NoteMood('fire', 'Fire', Color(0xFFFFD4D0), Icons.local_fire_department_outlined);
  static const clear = NoteMood('clear', 'Clear', Color(0xFFD4E8FF), Icons.wb_sunny_outlined);
  static const dusk = NoteMood('dusk', 'Dusk', Color(0xFFE8D9FF), Icons.nights_stay_outlined);

  static const all = [calm, fire, clear, dusk];

  static NoteMood of(String id) {
    for (final m in all) {
      if (m.id == id) return m;
    }
    return none;
  }

  Color paper(Color base) {
    if (id == 'none') return base;
    return Color.lerp(base, tint, 0.55) ?? base;
  }
}
