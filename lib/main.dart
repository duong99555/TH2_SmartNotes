import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_notes_app/theme.dart';
import 'package:smart_notes_app/widgets/note_card.dart';
import 'package:smart_notes_app/models/note.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Note',
      theme: appTheme,
      home: const NotesHomePage(),
    );
  }
}

// Note model moved to `lib/models/note.dart`.

class NotesHomePage extends StatefulWidget {
  const NotesHomePage({super.key});

  @override
  State<NotesHomePage> createState() => _NotesHomePageState();
}

class _NotesHomePageState extends State<NotesHomePage> {
  List<Note> _notes = [];
  String _query = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString('notes');
    if (jsonStr == null) {
      setState(() => _notes = []);
      return;
    }
    final list = jsonDecode(jsonStr) as List<dynamic>;
    setState(() {
      _notes = list.map((e) => Note.fromJson(e as Map<String, dynamic>)).toList();
      _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    });
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(_notes.map((n) => n.toJson()).toList());
    await prefs.setString('notes', jsonStr);
  }

  List<Note> get _filteredNotes {
    if (_query.isEmpty) return _notes;
    final q = _query.toLowerCase();
    return _notes
        .where((n) =>
            n.title.toLowerCase().contains(q) ||
            n.content.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _openEditor({Note? note}) async {
    final result = await Navigator.of(context).push<Note?>(
      MaterialPageRoute(
        builder: (_) => NoteEditorPage(note: note),
      ),
    );

    if (result != null) {
      final idx = _notes.indexWhere((n) => n.id == result.id);
      setState(() {
        if (idx >= 0) {
          _notes[idx] = result;
        } else {
          _notes.insert(0, result);
        }
      });
      await _saveNotes();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredNotes;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Note -Lê Hồng Dương - 2351060434'),
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Tìm ghi chú...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.note_outlined,
                          size: 80,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Bạn chưa có ghi chú nào, hãy tạo mới nhé!',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : MasonryGridView.count(
                    crossAxisCount: 2,
                    padding: const EdgeInsets.all(12),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final note = items[index];
                      return NoteCard(
                        note: note,
                        onTap: () => _openEditor(note: note),
                        onDelete: () {},
                        onConfirmDelete: (deletedNote) async {
                          setState(() =>
                              _notes.removeWhere((n) => n.id == deletedNote.id));
                          await _saveNotes();
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }
}
// NoteCard moved to `lib/widgets/note_card.dart`.

class NoteEditorPage extends StatefulWidget {
  final Note? note;

  const NoteEditorPage({super.key, this.note});

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.note?.title ?? '');
    _contentCtrl = TextEditingController(text: widget.note?.content ?? '');
  }

  Future<void> _saveAndPop() async {
    final title = _titleCtrl.text.trim();
    final content = _contentCtrl.text;
    if (title.isEmpty && content.trim().isEmpty) {
      Navigator.of(context).pop(null);
      return;
    }

    final id =
        widget.note?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    final note = Note(
      id: id,
      title: title,
      content: content,
      updatedAt: DateTime.now(),
    );
    Navigator.of(context).pop(note);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return WillPopScope(
      onWillPop: () async {
        await _saveAndPop();
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Soạn ghi chú'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _saveAndPop(),
          ),
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _titleCtrl,
                  decoration: InputDecoration(
                    hintText: 'Tiêu đề',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintStyle: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.grey[400],
                    ),
                  ),
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Divider(thickness: 1, color: Colors.grey[300]),
                const SizedBox(height: 12),
                TextField(
                  controller: _contentCtrl,
                  decoration: InputDecoration(
                    hintText: 'Nhập nội dung...',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[400],
                    ),
                  ),
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }
}
