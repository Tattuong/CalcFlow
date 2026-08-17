import 'package:flutter/foundation.dart';

import '../core/notes/lumen_note.dart';
import '../core/notes/note_templates.dart';
import '../core/services/storage_service.dart';
import '../models/note.dart';

class NotesProvider extends ChangeNotifier {
  static const _notesKey = 'cfl_notes';
  static const _spacesKey = 'cfl_spaces';
  static const _onboardingKey = 'cfl_onboarding_done';
  static const _pinKey = 'cfl_lock_pin';
  static const _tomorrowLineKey = 'cfl_tomorrow_line';
  static const _tomorrowForKey = 'cfl_tomorrow_for';

  final List<Note> _notes = [];
  final List<NoteSpace> _spaces = [];
  String _query = '';
  String? _spaceFilter;
  String? _tagFilter;
  String? _lockPin;
  bool _onboardingComplete = false;
  bool _initialized = false;
  String? _tomorrowLine;
  String? _tomorrowFor;

  List<Note> get notes => List.unmodifiable(_notes);
  List<NoteSpace> get spaces => List.unmodifiable(_spaces);
  String get query => _query;
  String? get spaceFilter => _spaceFilter;
  String? get tagFilter => _tagFilter;
  bool get hasLockPin => _lockPin != null && _lockPin!.isNotEmpty;
  bool get onboardingComplete => _onboardingComplete;
  bool get isInitialized => _initialized;
  String? get tomorrowLine => _tomorrowLine;
  bool get hasLineForTomorrow =>
      _tomorrowLine != null && _tomorrowLine!.trim().isNotEmpty && _tomorrowFor == LumenNote.dayKey(DateTime.now().add(const Duration(days: 1)));

  List<Note> get desk {
    return _notes.where((n) => !n.isEmpty && !n.archived && !n.isTrashed).toList();
  }

  List<Note> get visible {
    var list = desk;
    if (_spaceFilter != null) {
      list = list.where((n) => n.spaceId == _spaceFilter).toList();
    }
    if (_tagFilter != null) {
      list = list.where((n) => n.tags.contains(_tagFilter)).toList();
    }
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((n) {
        return n.title.toLowerCase().contains(q) || n.body.toLowerCase().contains(q) || n.tags.any((t) => t.contains(q));
      }).toList();
    }
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  List<Note> get pinned => visible.where((n) => n.pinned && n.kind != NoteKind.today).toList();
  List<Note> get recent => visible.where((n) => !n.pinned && n.kind != NoteKind.today).toList();

  Note? get today {
    final key = LumenNote.dayKey();
    for (final n in _notes) {
      if (n.kind == NoteKind.today && n.dayKey == key) return n;
    }
    return null;
  }

  int countIn(String spaceId) => desk.where((n) => n.spaceId == spaceId).length;

  List<Note> get archived => _notes.where((n) => n.archived && !n.isTrashed && !n.isEmpty).toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  List<Note> get trashed => _notes.where((n) => n.isTrashed).toList()..sort((a, b) => b.trashedAt!.compareTo(a.trashedAt!));
  List<Note> get flagged => desk.where((n) => n.flagged && n.kind != NoteKind.today).toList();
  List<Note> get due => desk.where((n) => n.isDue).toList();
  List<Note> get pastDays => _notes.where((n) => n.kind == NoteKind.today && n.dayKey != LumenNote.dayKey() && !n.isTrashed).toList()
    ..sort((a, b) => (b.dayKey ?? '').compareTo(a.dayKey ?? ''));

  List<String> get allTags {
    final tags = <String>{};
    for (final n in desk) {
      tags.addAll(n.tags);
    }
    final list = tags.toList()..sort();
    return list;
  }

  int get notesThisWeek {
    final start = DateTime.now().subtract(const Duration(days: 7));
    return desk.where((n) => n.kind != NoteKind.today && n.updatedAt.isAfter(start)).length;
  }

  int get todayStreak {
    var streak = 0;
    var day = DateTime.now();
    for (var i = 0; i < 365; i++) {
      final key = LumenNote.dayKey(day);
      final page = _notes.where((n) => n.kind == NoteKind.today && n.dayKey == key && n.body.trim().isNotEmpty);
      if (page.isEmpty) {
        if (i == 0) {
          day = day.subtract(const Duration(days: 1));
          continue;
        }
        break;
      }
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  String exportAll() {
    final buf = StringBuffer('CalcFlow\n');
    for (final n in desk) {
      buf.writeln('---');
      buf.writeln(n.title.isEmpty ? 'Untitled' : n.title);
      if (n.body.trim().isNotEmpty) buf.writeln(n.body.trim());
    }
    return buf.toString();
  }

  Future<void> init() async {
    if (_initialized) return;
    _onboardingComplete = await StorageService.instance.getBool(_onboardingKey) ?? false;
    _lockPin = await StorageService.instance.getString(_pinKey);
    final rawNotes = await StorageService.instance.getDataList(_notesKey);
    _notes
      ..clear()
      ..addAll((rawNotes ?? []).map(Note.fromJson));
    final rawSpaces = await StorageService.instance.getDataList(_spacesKey);
    _spaces
      ..clear()
      ..addAll(rawSpaces == null || rawSpaces.isEmpty ? NoteSpace.defaults : rawSpaces.map(NoteSpace.fromJson));
    if (!_spaces.any((s) => s.id == 'ideas')) {
      _spaces.add(const NoteSpace(id: 'ideas', name: 'Ideas', color: 0));
    }
    _tomorrowLine = await StorageService.instance.getString(_tomorrowLineKey);
    _tomorrowFor = await StorageService.instance.getString(_tomorrowForKey);
    final seeded = await StorageService.instance.getBool('cfl_demo_seed') ?? false;
    if (!seeded && _notes.where((n) => n.kind != NoteKind.today && !n.isEmpty).isEmpty) {
      final now = DateTime.now();
      _notes.insertAll(0, [
        Note(
          id: 'seed_shop',
          title: 'Shopping list',
          body: '- Milk\n- Eggs\n- Bread',
          color: 0,
          pinned: false,
          spaceId: 'home',
          kind: NoteKind.list,
          createdAt: now.subtract(const Duration(hours: 5)),
          updatedAt: now.subtract(const Duration(hours: 5)),
        ),
        Note(
          id: 'seed_meet',
          title: 'Meeting at 3PM',
          body: 'Bring the calc for the budget.',
          color: 1,
          pinned: false,
          spaceId: 'work',
          kind: NoteKind.note,
          createdAt: now.subtract(const Duration(hours: 3)),
          updatedAt: now.subtract(const Duration(hours: 3)),
        ),
        Note(
          id: 'seed_call',
          title: 'Call Mom',
          body: '',
          color: 2,
          pinned: false,
          spaceId: 'home',
          kind: NoteKind.note,
          createdAt: now.subtract(const Duration(hours: 1)),
          updatedAt: now.subtract(const Duration(hours: 1)),
        ),
      ]);
      await StorageService.instance.saveBool('cfl_demo_seed', true);
    }
    ensureToday();
    await _deliverTomorrow();
    _purgeOldTrash();
    await _save();
    _initialized = true;
    notifyListeners();
  }

  Note ensureToday() {
    final existing = today;
    if (existing != null) return existing;
    final now = DateTime.now();
    final key = LumenNote.dayKey(now);
    final note = Note(
      id: 'today_$key',
      title: LumenNote.todayTitle(now),
      body: '',
      color: 0,
      pinned: false,
      spaceId: 'home',
      kind: NoteKind.today,
      mood: 'clear',
      dayKey: key,
      createdAt: now,
      updatedAt: now,
    );
    _notes.insert(0, note);
    return note;
  }

  Future<void> completeOnboarding() async {
    _onboardingComplete = true;
    await StorageService.instance.saveBool(_onboardingKey, true);
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void setSpaceFilter(String? id) {
    _spaceFilter = id;
    notifyListeners();
  }

  void setTagFilter(String? tag) {
    _tagFilter = tag;
    notifyListeners();
  }

  void _purgeOldTrash() {
    final cut = DateTime.now().subtract(const Duration(days: 14));
    _notes.removeWhere((n) => n.trashedAt != null && n.trashedAt!.isBefore(cut));
  }

  Future<void> setLockPin(String pin) async {
    _lockPin = pin.trim();
    await StorageService.instance.saveString(_pinKey, _lockPin!);
    notifyListeners();
  }

  bool unlockWith(String pin) => _lockPin != null && pin.trim() == _lockPin;

  Note createFromTemplate(NoteTemplate tpl) {
    final now = DateTime.now();
    final note = Note(
      id: 'n_${now.microsecondsSinceEpoch}',
      title: '',
      body: tpl.body,
      color: tpl.color,
      pinned: false,
      spaceId: _spaceFilter ?? 'later',
      kind: tpl.kind,
      mood: tpl.mood,
      createdAt: now,
      updatedAt: now,
    );
    _notes.insert(0, note);
    return note;
  }

  Future<Note?> duplicate(String id) async {
    final i = _notes.indexWhere((n) => n.id == id);
    if (i < 0) return null;
    final src = _notes[i];
    if (src.kind == NoteKind.today) return src;
    final now = DateTime.now();
    final note = Note(
      id: 'n_${now.microsecondsSinceEpoch}',
      title: src.title.isEmpty ? '' : '${src.title} copy',
      body: src.body,
      color: src.color,
      pinned: false,
      spaceId: src.spaceId,
      kind: src.kind == NoteKind.today ? NoteKind.note : src.kind,
      mood: src.mood,
      flagged: src.flagged,
      createdAt: now,
      updatedAt: now,
    );
    _notes.insert(0, note);
    await _save();
    notifyListeners();
    return note;
  }

  Future<void> archive(String id, {required bool value}) async {
    await _patch(id, (n) => n.copyWith(archived: value, updatedAt: DateTime.now()));
  }

  Future<void> flag(String id) async {
    await _patch(id, (n) => n.copyWith(flagged: !n.flagged, updatedAt: DateTime.now()));
  }

  Future<void> lock(String id, {required bool value}) async {
    await _patch(id, (n) => n.copyWith(locked: value, updatedAt: DateTime.now()));
  }

  Future<void> remind(String id, DateTime? at) async {
    await _patch(id, (n) => n.copyWith(remindAt: at, clearRemind: at == null, updatedAt: DateTime.now()));
  }

  Future<void> trash(String id) async {
    await _patch(id, (n) => n.copyWith(trashedAt: DateTime.now(), archived: false));
  }

  Future<void> restore(String id) async {
    await _patch(id, (n) => n.copyWith(clearTrash: true, archived: false, updatedAt: DateTime.now()));
  }

  Future<void> emptyTrash() async {
    _notes.removeWhere((n) => n.isTrashed);
    await _save();
    notifyListeners();
  }

  Future<void> _patch(String id, Note Function(Note) fn) async {
    final i = _notes.indexWhere((n) => n.id == id);
    if (i < 0) return;
    _notes[i] = fn(_notes[i]);
    await _save();
    notifyListeners();
  }

  Note createDraft({String? spaceId, int color = 0, NoteKind kind = NoteKind.note, String? body}) {
    if (kind == NoteKind.today) return ensureToday();
    final now = DateTime.now();
    final note = Note(
      id: 'n_${now.microsecondsSinceEpoch}',
      title: '',
      body: body ?? (kind == NoteKind.list ? '- [ ] ' : ''),
      color: color,
      pinned: false,
      spaceId: spaceId ?? _spaceFilter ?? 'later',
      kind: kind,
      createdAt: now,
      updatedAt: now,
    );
    _notes.insert(0, note);
    return note;
  }

  Future<void> leaveForTomorrow(String line) async {
    final text = line.trim();
    if (text.isEmpty) return;
    _tomorrowLine = text;
    _tomorrowFor = LumenNote.dayKey(DateTime.now().add(const Duration(days: 1)));
    await StorageService.instance.saveString(_tomorrowLineKey, _tomorrowLine!);
    await StorageService.instance.saveString(_tomorrowForKey, _tomorrowFor!);
    notifyListeners();
  }

  Future<void> _deliverTomorrow() async {
    final line = _tomorrowLine?.trim();
    if (line == null || line.isEmpty) return;
    if (_tomorrowFor != LumenNote.dayKey()) return;
    final page = ensureToday();
    final i = _notes.indexWhere((n) => n.id == page.id);
    if (i >= 0) {
      final body = page.body.trim().isEmpty ? line : '$line\n${page.body}';
      _notes[i] = page.copyWith(body: body, updatedAt: DateTime.now());
    }
    _tomorrowLine = null;
    _tomorrowFor = null;
    await StorageService.instance.saveString(_tomorrowLineKey, '');
    await StorageService.instance.saveString(_tomorrowForKey, '');
  }

  Future<Note> saveCalculation({required String expression, required String result}) async {
    final now = DateTime.now();
    final note = Note(
      id: 'n_${now.microsecondsSinceEpoch}',
      title: '= $result',
      body: expression,
      color: 0,
      pinned: false,
      spaceId: _spaceFilter ?? 'later',
      kind: NoteKind.calc,
      createdAt: now,
      updatedAt: now,
    );
    _notes.insert(0, note);
    await _save();
    notifyListeners();
    return note;
  }

  Future<Note> createQuickNote(String line) async {
    final text = line.trim();
    final note = createDraft(body: text, kind: text.startsWith('-') ? NoteKind.list : NoteKind.note);
    await _save();
    notifyListeners();
    return note;
  }

  Future<Note> catchLine(String line) => createQuickNote(line);

  Future<void> toggleCheck(String id, int index) async {
    final i = _notes.indexWhere((n) => n.id == id);
    if (i < 0) return;
    _notes[i] = _notes[i].copyWith(
      body: LumenNote.toggleLine(_notes[i].body, index),
      updatedAt: DateTime.now(),
    );
    await _save();
    notifyListeners();
  }

  Future<void> upsert(Note note) async {
    final i = _notes.indexWhere((n) => n.id == note.id);
    if (i < 0) {
      _notes.insert(0, note);
    } else {
      _notes[i] = note;
    }
    if (note.isEmpty) {
      _notes.removeWhere((n) => n.id == note.id);
    }
    await _save();
    notifyListeners();
  }

  Future<void> togglePin(String id) async {
    final i = _notes.indexWhere((n) => n.id == id);
    if (i < 0) return;
    _notes[i] = _notes[i].copyWith(pinned: !_notes[i].pinned, updatedAt: DateTime.now());
    await _save();
    notifyListeners();
  }

  Future<void> delete(String id) => trash(id);

  Future<NoteSpace?> addSpace(String name, {required bool allowed}) async {
    if (!allowed) return null;
    final space = NoteSpace(
      id: 's_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'Space' : name.trim(),
      color: _spaces.length % 6,
    );
    _spaces.add(space);
    await _save();
    notifyListeners();
    return space;
  }

  Future<void> _save() async {
    await StorageService.instance.saveDataList(_notesKey, _notes.map((n) => n.toJson()).toList());
    await StorageService.instance.saveDataList(_spacesKey, _spaces.map((s) => s.toJson()).toList());
  }
}
