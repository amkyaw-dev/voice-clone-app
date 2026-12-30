import 'notes_store_io.dart' if (dart.library.html) 'notes_store_web.dart'
    as impl;

class Note {
  const Note({required this.id, required this.text, required this.createdAt});

  final String id;
  final String text;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'] as String,
        text: json['text'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// Persists the voice notes recorded on the Auto Writing page, newest first.
Future<List<Note>> loadNotes() => impl.loadNotes();

Future<void> saveNote(Note note) => impl.saveNote(note);

Future<void> deleteNote(String id) => impl.deleteNote(id);