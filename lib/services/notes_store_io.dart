import 'dart:convert';
import 'dart:io';

import 'file_store.dart' show outputDirectory;
import 'notes_store.dart' show Note;

Future<File> _notesFile() async =>
    File('${await outputDirectory()}/notes.json');

Future<List<Note>> loadNotes() async {
  try {
    final File file = await _notesFile();
    if (!await file.exists()) return <Note>[];
    final List<dynamic> raw =
        jsonDecode(await file.readAsString()) as List<dynamic>;
    final List<Note> notes = <Note>[
      for (final dynamic item in raw) Note.fromJson(item as Map<String, dynamic>),
    ]..sort((Note a, Note b) => b.createdAt.compareTo(a.createdAt));
    return notes;
  } catch (_) {
    return <Note>[];
  }
}

Future<void> saveNote(Note note) async {
  final List<Note> notes = await loadNotes();
  notes
    ..removeWhere((Note n) => n.id == note.id)
    ..add(note)
    ..sort((Note a, Note b) => b.createdAt.compareTo(a.createdAt));
  await _write([for (final Note n in notes) n.toJson()]);
}

Future<void> deleteNote(String id) async {
  final List<Note> notes = await loadNotes()
    ..removeWhere((Note n) => n.id == id);
  await _write([for (final Note n in notes) n.toJson()]);
}

Future<void> _write(List<Map<String, dynamic>> items) async {
  final File file = await _notesFile();
  await file.parent.create(recursive: true);
  final File tmp = File('${file.path}.tmp');
  await tmp.writeAsString(jsonEncode(items));
  await tmp.rename(file.path);
}