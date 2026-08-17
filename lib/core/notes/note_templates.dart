import '../../models/note.dart';

class NoteTemplate {
  final String id;
  final String titleKey;
  final String body;
  final NoteKind kind;
  final String mood;
  final int color;

  const NoteTemplate({
    required this.id,
    required this.titleKey,
    required this.body,
    required this.kind,
    required this.mood,
    required this.color,
  });

  static const all = [
    NoteTemplate(
      id: 'meeting',
      titleKey: 'tplMeeting',
      body: 'With:\n- [ ] Point 1\n- [ ] Point 2\n- [ ] Next step\n#meeting',
      kind: NoteKind.list,
      mood: 'clear',
      color: 3,
    ),
    NoteTemplate(
      id: 'shop',
      titleKey: 'tplShop',
      body: '- [ ] \n- [ ] \n- [ ] \n#shop',
      kind: NoteKind.list,
      mood: 'fire',
      color: 5,
    ),
    NoteTemplate(
      id: 'idea',
      titleKey: 'tplIdea',
      body: 'The spark:\n\nWhy it matters:\n\n#idea',
      kind: NoteKind.note,
      mood: 'dusk',
      color: 4,
    ),
    NoteTemplate(
      id: 'journal',
      titleKey: 'tplJournal',
      body: 'I noticed:\n\nI want:\n\n#journal',
      kind: NoteKind.note,
      mood: 'calm',
      color: 1,
    ),
    NoteTemplate(
      id: 'gratitude',
      titleKey: 'tplThanks',
      body: '- [ ] One\n- [ ] Two\n- [ ] Three\n#thanks',
      kind: NoteKind.list,
      mood: 'calm',
      color: 0,
    ),
  ];
}
