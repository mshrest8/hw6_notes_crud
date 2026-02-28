import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() {
  runApp(const NotesApp());
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HW6 Notes CRUD',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const NotesHomePage(),
    );
  }
}

/* ================= MODEL ================= */

class Note {
  final int? id;
  final String title;
  final String content;
  final String createdAt;

  Note({
    this.id,
    required this.title,
    required this.content,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'content': content,
        'createdAt': createdAt,
      };

  static Note fromMap(Map<String, Object?> map) {
    return Note(
      id: map['id'] as int?,
      title: map['title'] as String,
      content: map['content'] as String,
      createdAt: map['createdAt'] as String,
    );
  }
}

/* ================= DATABASE ================= */

class NotesDb {
  static final NotesDb instance = NotesDb._();
  NotesDb._();

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();

    // ✅ FIXED join conflict
    final path = p.join(dbPath, 'notes_hw6.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
        CREATE TABLE notes(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT,
          content TEXT,
          createdAt TEXT
        )
        ''');
      },
    );
  }

  Future<List<Note>> getNotes() async {
    final database = await db;
    final result = await database.query('notes', orderBy: 'id DESC');
    return result.map((e) => Note.fromMap(e)).toList();
  }

  Future<void> insert(Note note) async {
    final database = await db;
    await database.insert('notes', note.toMap());
  }

  Future<void> update(Note note) async {
    final database = await db;
    await database.update(
      'notes',
      note.toMap(),
      where: 'id=?',
      whereArgs: [note.id],
    );
  }

  Future<void> delete(int id) async {
    final database = await db;
    await database.delete('notes', where: 'id=?', whereArgs: [id]);
  }
}

/* ================= HOME PAGE ================= */

class NotesHomePage extends StatefulWidget {
  const NotesHomePage({super.key});

  @override
  State<NotesHomePage> createState() => _NotesHomePageState();
}

class _NotesHomePageState extends State<NotesHomePage> {
  late Future<List<Note>> notes;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  void refresh() {
    notes = NotesDb.instance.getNotes();
    setState(() {});
  }

  Future<void> openEditor({Note? note}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditor(note: note),
      ),
    );

    if (result == true) refresh();
  }

  Future<void> delete(Note note) async {
    await NotesDb.instance.delete(note.id!);
    refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("HW6 Notes CRUD")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => openEditor(),
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Note>>(
        future: notes,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!;

          if (data.isEmpty) {
            return const Center(child: Text("No Notes Yet"));
          }

          return ListView.builder(
            itemCount: data.length,
            itemBuilder: (_, i) {
              final note = data[i];

              return Card(
                child: ListTile(
                  title: Text(note.title),
                  subtitle: Text(note.content),
                  onTap: () => openEditor(note: note),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => delete(note),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/* ================= EDITOR ================= */

class NoteEditor extends StatefulWidget {
  final Note? note;
  const NoteEditor({super.key, this.note});

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  final titleController = TextEditingController();
  final contentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.note != null) {
      titleController.text = widget.note!.title;
      contentController.text = widget.note!.content;
    }
  }

  String now() => DateTime.now().toString();

  Future<void> save() async {
    if (widget.note == null) {
      await NotesDb.instance.insert(
        Note(
          title: titleController.text,
          content: contentController.text,
          createdAt: now(),
        ),
      );
    } else {
      await NotesDb.instance.update(
        Note(
          id: widget.note!.id,
          title: titleController.text,
          content: contentController.text,
          createdAt: widget.note!.createdAt,
        ),
      );
    }

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title:
              Text(widget.note == null ? "Add Note" : "Edit Note")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: titleController,
              decoration:
                  const InputDecoration(labelText: "Title"),
            ),
            TextField(
              controller: contentController,
              decoration:
                  const InputDecoration(labelText: "Content"),
              maxLines: 5,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: save,
              child: const Text("Save"),
            )
          ],
        ),
      ),
    );
  }
}