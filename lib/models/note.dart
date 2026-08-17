class NoteSpace {
  final String id;
  final String name;
  final int color;

  const NoteSpace({
    required this.id,
    required this.name,
    required this.color,
  });

  NoteSpace copyWith({String? name, int? color}) => NoteSpace(
        id: id,
        name: name ?? this.name,
        color: color ?? this.color,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'color': color};

  factory NoteSpace.fromJson(Map<String, dynamic> json) => NoteSpace(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Space',
        color: json['color'] as int? ?? 0,
      );

  static const defaults = [
    NoteSpace(id: 'travel', name: 'Travel', color: 5),
    NoteSpace(id: 'home', name: 'Home', color: 1),
    NoteSpace(id: 'work', name: 'Work', color: 3),
    NoteSpace(id: 'later', name: 'Later', color: 4),
    NoteSpace(id: 'ideas', name: 'Ideas', color: 0),
  ];
}

enum NoteKind { note, list, today, calc }

class Note {
  final String id;
  final String title;
  final String body;
  final int color;
  final bool pinned;
  final String spaceId;
  final NoteKind kind;
  final String mood;
  final String? dayKey;
  final bool archived;
  final bool flagged;
  final bool locked;
  final DateTime? remindAt;
  final DateTime? trashedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.color,
    required this.pinned,
    required this.spaceId,
    this.kind = NoteKind.note,
    this.mood = 'none',
    this.dayKey,
    this.archived = false,
    this.flagged = false,
    this.locked = false,
    this.remindAt,
    this.trashedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isTrashed => trashedAt != null;
  bool get isDue {
    if (remindAt == null || isTrashed || archived) return false;
    return !remindAt!.isAfter(DateTime.now());
  }

  List<String> get tags {
    final found = RegExp(r'#([A-Za-z0-9_]{2,24})').allMatches('$title\n$body');
    return found.map((m) => m.group(1)!.toLowerCase()).toSet().toList();
  }

  int get wordCount {
    final words = '$title $body'.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.length;
  }

  bool get isEmpty => kind != NoteKind.today && title.trim().isEmpty && body.trim().isEmpty;

  String get preview {
    final t = title.trim();
    if (t.isNotEmpty) return t;
    final b = body.trim();
    if (b.isEmpty) return 'Untitled';
    return b.split('\n').first;
  }

  String get snippet {
    final b = body.trim();
    if (b.isEmpty) return '';
    return b.replaceAll('\n', ' ');
  }

  Note copyWith({
    String? title,
    String? body,
    int? color,
    bool? pinned,
    String? spaceId,
    NoteKind? kind,
    String? mood,
    String? dayKey,
    bool? archived,
    bool? flagged,
    bool? locked,
    DateTime? remindAt,
    bool clearRemind = false,
    DateTime? trashedAt,
    bool clearTrash = false,
    DateTime? updatedAt,
  }) =>
      Note(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        color: color ?? this.color,
        pinned: pinned ?? this.pinned,
        spaceId: spaceId ?? this.spaceId,
        kind: kind ?? this.kind,
        mood: mood ?? this.mood,
        dayKey: dayKey ?? this.dayKey,
        archived: archived ?? this.archived,
        flagged: flagged ?? this.flagged,
        locked: locked ?? this.locked,
        remindAt: clearRemind ? null : (remindAt ?? this.remindAt),
        trashedAt: clearTrash ? null : (trashedAt ?? this.trashedAt),
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'color': color,
        'pinned': pinned,
        'spaceId': spaceId,
        'kind': kind.name,
        'mood': mood,
        'dayKey': dayKey,
        'archived': archived,
        'flagged': flagged,
        'locked': locked,
        'remindAt': remindAt?.toIso8601String(),
        'trashedAt': trashedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        color: json['color'] as int? ?? 0,
        pinned: json['pinned'] as bool? ?? false,
        spaceId: json['spaceId'] as String? ?? 'later',
        kind: NoteKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => NoteKind.note,
        ),
        mood: json['mood'] as String? ?? 'none',
        dayKey: json['dayKey'] as String?,
        archived: json['archived'] as bool? ?? false,
        flagged: json['flagged'] as bool? ?? false,
        locked: json['locked'] as bool? ?? false,
        remindAt: DateTime.tryParse(json['remindAt'] as String? ?? ''),
        trashedAt: DateTime.tryParse(json['trashedAt'] as String? ?? ''),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      );
}
