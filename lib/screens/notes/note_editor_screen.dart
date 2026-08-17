import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../models/app_theme_preset.dart';
import '../../models/note.dart';
import '../../providers/notes_provider.dart';
import '../../providers/shop_provider.dart';

class NoteEditorScreen extends StatefulWidget {
  final Note note;

  const NoteEditorScreen({super.key, required this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  late bool _pinned;
  var _dirty = false;

  bool get _isCalc => widget.note.kind == NoteKind.calc;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.note.title);
    _body = TextEditingController(text: widget.note.body);
    _pinned = widget.note.pinned;
    _title.addListener(_mark);
    _body.addListener(_mark);
  }

  void _mark() {
    _dirty = true;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _persist() async {
    final next = widget.note.copyWith(
      title: _title.text,
      body: _body.text,
      pinned: _pinned,
      updatedAt: DateTime.now(),
    );
    await context.read<NotesProvider>().upsert(next);
    if (_dirty && !next.isEmpty && mounted) {
      await context.read<ShopProvider>().rewardForNoteSave();
    }
    _dirty = false;
  }

  Future<void> _leave() async {
    await _persist();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.ink(context);
    final accent = context.lumenAccent;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _leave();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _leave,
                        icon: Icon(Icons.arrow_back_rounded, color: ink),
                      ),
                      if (_isCalc)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(Icons.calculate_outlined, color: accent, size: 22),
                        ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => setState(() {
                          _pinned = !_pinned;
                          _dirty = true;
                        }),
                        icon: Icon(_pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, color: ink),
                      ),
                      IconButton(
                        onPressed: () {
                          final text = [_title.text, _body.text].where((s) => s.trim().isNotEmpty).join('\n');
                          if (text.isEmpty) return;
                          Share.share(text);
                        },
                        icon: Icon(Icons.ios_share_rounded, color: ink),
                      ),
                      IconButton(
                        onPressed: () async {
                          await context.read<NotesProvider>().delete(widget.note.id);
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
                    children: [
                      TextField(
                        controller: _title,
                        style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: ink, height: 1.2),
                        decoration: InputDecoration(
                          hintText: AppStrings.t(context, 'noteTitle'),
                          hintStyle: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.muted(context)),
                          border: InputBorder.none,
                        ),
                        textCapitalization: TextCapitalization.sentences,
                      ),
                      TextField(
                        controller: _body,
                        maxLines: null,
                        minLines: 10,
                        style: GoogleFonts.nunito(
                          fontSize: _isCalc ? 22 : 18,
                          fontWeight: _isCalc ? FontWeight.w700 : FontWeight.w500,
                          color: ink,
                          height: 1.45,
                        ),
                        decoration: InputDecoration(
                          hintText: AppStrings.t(context, 'noteBody'),
                          hintStyle: GoogleFonts.nunito(fontSize: 18, color: AppColors.muted(context)),
                          border: InputBorder.none,
                        ),
                        textCapitalization: TextCapitalization.sentences,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
