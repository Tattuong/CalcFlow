import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../models/note.dart';
import '../../providers/notes_provider.dart';
import 'note_editor_screen.dart';

enum NoteTray { archive, trash, flagged, due, past }

class NoteTrayScreen extends StatelessWidget {
  final NoteTray tray;

  const NoteTrayScreen({super.key, required this.tray});

  String _title(BuildContext context) => switch (tray) {
        NoteTray.archive => AppStrings.t(context, 'archived'),
        NoteTray.trash => AppStrings.t(context, 'trash'),
        NoteTray.flagged => AppStrings.t(context, 'flagged'),
        NoteTray.due => AppStrings.t(context, 'due'),
        NoteTray.past => AppStrings.t(context, 'pastDays'),
      };

  List<Note> _list(NotesProvider notes) => switch (tray) {
        NoteTray.archive => notes.archived,
        NoteTray.trash => notes.trashed,
        NoteTray.flagged => notes.flagged,
        NoteTray.due => notes.due,
        NoteTray.past => notes.pastDays,
      };

  @override
  Widget build(BuildContext context) {
    final notes = context.watch<NotesProvider>();
    final items = _list(notes);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_title(context), style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        actions: [
          if (tray == NoteTray.trash && items.isNotEmpty)
            TextButton(
              onPressed: () => notes.emptyTrash(),
              child: Text(AppStrings.t(context, 'emptyTrash')),
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(child: Text(AppStrings.t(context, 'noMatches'), style: GoogleFonts.nunito(color: AppColors.textMuted)))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final note = items[i];
                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: ListTile(
                    title: Text(note.preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
                    subtitle: Text(note.snippet, maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () async {
                      if (tray == NoteTray.trash) {
                        await notes.restore(note.id);
                      }
                      if (!context.mounted) return;
                      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NoteEditorScreen(note: note)));
                    },
                    trailing: tray == NoteTray.archive
                        ? IconButton(icon: const Icon(Icons.unarchive_outlined), onPressed: () => notes.archive(note.id, value: false))
                        : tray == NoteTray.trash
                            ? IconButton(icon: const Icon(Icons.restore_outlined), onPressed: () => notes.restore(note.id))
                            : const Icon(Icons.chevron_right_rounded),
                  ),
                );
              },
            ),
    );
  }
}
