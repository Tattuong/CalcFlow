import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/sound_service.dart';
import '../../models/app_theme_preset.dart';
import '../../models/note.dart';
import '../../providers/notes_provider.dart';
import '../notes/note_editor_screen.dart';

class NotesHomeScreen extends StatelessWidget {
  const NotesHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notes = context.watch<NotesProvider>();
    final list = notes.visible.where((n) => n.kind != NoteKind.today).toList();
    final ink = AppColors.ink(context);

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(AppStrings.t(context, 'notes'), style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: context.lumenAccent)),
                ),
                IconButton(
                  onPressed: () async {
                    SoundService.instance.tap();
                    final draft = notes.createDraft();
                    await notes.upsert(draft);
                    if (context.mounted) {
                      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => NoteEditorScreen(note: draft)));
                    }
                  },
                  icon: Icon(Icons.add_rounded, color: ink),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: TextField(
              onChanged: notes.setQuery,
              style: GoogleFonts.nunito(color: ink),
              decoration: InputDecoration(
                hintText: AppStrings.t(context, 'searchNotes'),
                filled: true,
                fillColor: AppColors.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                prefixIcon: Icon(Icons.search_rounded, color: AppColors.muted(context)),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text(AppStrings.t(context, 'notesEmpty'), style: GoogleFonts.nunito(color: AppColors.muted(context))))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final n = list[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Dismissible(
                          key: ValueKey(n.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(18)),
                            child: const Icon(Icons.delete_outline, color: AppColors.error),
                          ),
                          onDismissed: (_) => notes.trash(n.id),
                          child: Material(
                            color: AppColors.card(context),
                            borderRadius: BorderRadius.circular(18),
                            child: ListTile(
                              onTap: () {
                                SoundService.instance.tap();
                                Navigator.push(context, MaterialPageRoute<void>(builder: (_) => NoteEditorScreen(note: n)));
                              },
                              leading: Icon(
                                n.kind == NoteKind.calc ? Icons.calculate_outlined : Icons.sticky_note_2_outlined,
                                color: context.lumenAccent,
                              ),
                              title: Text(n.preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: ink)),
                              subtitle: n.snippet.isEmpty ? null : Text(n.snippet, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.nunito(color: AppColors.muted(context))),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
