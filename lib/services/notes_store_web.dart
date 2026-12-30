import 'notes_store.dart' show Note;

/// In-memory notes for the web demo (no file system in the browser).
final List<Note> _memory = <Note>[];

Future<List<Note>> loadNotes() async =>
    List<Note>.from(_memory)
      ..sort((Note a, Note b) => b.createdAt.compareTo(a.createdAt));

Future<void> saveNote(Note note) async {
  _memory
    ..removeWhere((Note n) => n.id == note.id)
    ..add(note);
}

Future<void> deleteNote(String id) async {
  _memory.removeWhere((Note n) => n.id == id);
}