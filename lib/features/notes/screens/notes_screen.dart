import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/note_item.dart';
import '../../../domain/models/subject.dart';

// ---------------------------------------------------------------------------
// Rich Note Block Model (stored cleanly as JSON inside NoteItem.body)
// ---------------------------------------------------------------------------

enum _BlockType { heading, subheading, body, bullet, checklist }

class _NoteBlock {
  _NoteBlock({
    required this.id,
    required this.text,
    this.type = _BlockType.body,
    this.isBold = false,
    this.isItalic = false,
    this.fontSize = 16,
    this.colorValue, // null = theme default text color
    this.align = TextAlign.start,
    this.checked = false,
  });

  final String id;
  String text;
  _BlockType type;
  bool isBold;
  bool isItalic;
  double fontSize;
  int? colorValue;
  TextAlign align;
  bool checked;

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'type': type.name,
        'isBold': isBold,
        'isItalic': isItalic,
        'fontSize': fontSize,
        'colorValue': colorValue,
        'align': align.name,
        'checked': checked,
      };

  factory _NoteBlock.fromJson(Map<String, dynamic> json) {
    return _NoteBlock(
      id: (json['id'] as String?) ?? '${DateTime.now().microsecondsSinceEpoch}',
      text: (json['text'] as String?) ?? '',
      type: _BlockType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => _BlockType.body,
      ),
      isBold: (json['isBold'] as bool?) ?? false,
      isItalic: (json['isItalic'] as bool?) ?? false,
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 16,
      colorValue: (json['colorValue'] as num?)?.toInt(),
      align: TextAlign.values.firstWhere(
        (e) => e.name == json['align'],
        orElse: () => TextAlign.start,
      ),
      checked: (json['checked'] as bool?) ?? false,
    );
  }
}

List<_NoteBlock> _parseNoteBody(String body) {
  if (body.trim().isEmpty) {
    return [_NoteBlock(id: 'b_0', text: '')];
  }
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic> && decoded['richNoteV1'] == true) {
      final rawBlocks = decoded['blocks'] as List? ?? const [];
      final list = rawBlocks
          .where((e) => e is Map)
          .map((e) => _NoteBlock.fromJson((e as Map).map((k, v) => MapEntry('$k', v))))
          .toList();
      if (list.isNotEmpty) return list;
    }
  } catch (_) {
    // Fallback for existing plain-text notes
  }
  return [
    _NoteBlock(id: 'b_0', text: body),
  ];
}

String _encodeNoteBlocks(List<_NoteBlock> blocks) {
  return jsonEncode({
    'richNoteV1': true,
    'blocks': blocks.map((b) => b.toJson()).toList(),
  });
}

String _extractPlainPreview(String body) {
  final blocks = _parseNoteBody(body);
  return blocks
      .map((b) => b.text.trim())
      .where((t) => t.isNotEmpty)
      .join(' · ')
      .replaceAll('\n', ' ');
}

// ---------------------------------------------------------------------------
// Notes List Screen
// ---------------------------------------------------------------------------

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final notes = ref.watch(notesProvider).asData?.value ?? const <NoteItem>[];
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final subjectMap = {for (final s in subjects) s.id: s};

    final filtered = _query.isEmpty
        ? notes
        : notes.where((n) {
            final q = _query.toLowerCase();
            final preview = _extractPlainPreview(n.body).toLowerCase();
            return n.title.toLowerCase().contains(q) || preview.contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Academic Notes')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Search notes…',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.note_alt_outlined, size: 42, color: colors.onSurfaceVariant),
                                const SizedBox(height: 10),
                                const Text('No notes yet'),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap + New note to open the full-screen editor.',
                                  style: TextStyle(color: colors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final note = filtered[index];
                            final subject = subjectMap[note.subjectId];
                            final preview = _extractPlainPreview(note.body);
                            return Card(
                              child: ListTile(
                                leading: Icon(Icons.note_alt_outlined, color: colors.primary),
                                title: Text(
                                  note.title,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${subject?.displayLabel ?? 'General'}${preview.isNotEmpty ? ' · $preview' : ''}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  tooltip: 'Delete note',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () =>
                                      ref.read(plannerRepositoryProvider).deleteNote(note.id),
                                ),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => _FullScreenNoteEditor(
                                      subjects: subjects,
                                      existing: note,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _FullScreenNoteEditor(subjects: subjects),
          ),
        ),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('New note'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Full-Screen Rich Note Viewer (Default) & Editor with Easy Formatting Toolbar
// ---------------------------------------------------------------------------

class _FullScreenNoteEditor extends ConsumerStatefulWidget {
  const _FullScreenNoteEditor({
    required this.subjects,
    this.existing,
  });

  final List<Subject> subjects;
  final NoteItem? existing;

  @override
  ConsumerState<_FullScreenNoteEditor> createState() => _FullScreenNoteEditorState();
}

class _FullScreenNoteEditorState extends ConsumerState<_FullScreenNoteEditor> {
  static const _colorPalette = <int?>[
    null, // Default theme text color
    0xFF175642, // Forest Green
    0xFF1D4ED8, // Cobalt Blue
    0xFFB91C1C, // Crimson Red
    0xFFB45309, // Amber / Orange
    0xFF6D28D9, // Purple
  ];

  late final TextEditingController _titleCtrl;
  final List<_NoteBlock> _blocks = [];
  final List<TextEditingController> _controllers = [];
  final List<FocusNode> _focusNodes = [];

  String? _subjectId;
  int _activeIndex = 0;
  bool _isEditing = false;
  bool _showColorPicker = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Existing note opens in Preview mode by default; new note opens in Write mode
    _isEditing = widget.existing == null;
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _subjectId = widget.existing?.subjectId;

    final parsed = widget.existing != null
        ? _parseNoteBody(widget.existing!.body)
        : [_NoteBlock(id: 'b_0', text: '')];

    for (final block in parsed) {
      _addBlockController(block);
    }
  }

  void _addBlockController(_NoteBlock block, {int? insertAt}) {
    final ctrl = TextEditingController(text: block.text);
    final node = FocusNode();
    node.addListener(() {
      if (node.hasFocus) {
        final idx = _focusNodes.indexOf(node);
        if (idx != -1 && idx != _activeIndex) {
          setState(() => _activeIndex = idx);
        }
      }
    });

    if (insertAt == null || insertAt >= _blocks.length) {
      _blocks.add(block);
      _controllers.add(ctrl);
      _focusNodes.add(node);
    } else {
      _blocks.insert(insertAt, block);
      _controllers.insert(insertAt, ctrl);
      _focusNodes.insert(insertAt, node);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _syncControllersToBlocks() {
    for (var i = 0; i < _blocks.length; i++) {
      _blocks[i].text = _controllers[i].text;
    }
  }

  _NoteBlock get _activeBlock => _blocks[_activeIndex.clamp(0, _blocks.length - 1)];

  void _insertNewBlock({_BlockType type = _BlockType.body}) {
    final insertPos = (_activeIndex + 1).clamp(0, _blocks.length);
    final newBlock = _NoteBlock(
      id: 'b_${DateTime.now().microsecondsSinceEpoch}',
      text: '',
      type: type,
      isBold: type == _BlockType.heading || type == _BlockType.subheading,
      fontSize: switch (type) {
        _BlockType.heading => 24,
        _BlockType.subheading => 19,
        _ => 16,
      },
    );

    setState(() {
      _addBlockController(newBlock, insertAt: insertPos);
      _activeIndex = insertPos;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && insertPos < _focusNodes.length) {
        _focusNodes[insertPos].requestFocus();
      }
    });
  }

  void _deleteActiveBlock() {
    if (_blocks.length <= 1) {
      _controllers[0].clear();
      setState(() => _blocks[0].text = '');
      return;
    }
    final removeIdx = _activeIndex;
    setState(() {
      _blocks.removeAt(removeIdx);
      _controllers.removeAt(removeIdx).dispose();
      _focusNodes.removeAt(removeIdx).dispose();
      _activeIndex = (removeIdx - 1).clamp(0, _blocks.length - 1);
    });
  }

  void _applyBlockType(_BlockType type) {
    setState(() {
      final b = _activeBlock;
      b.type = type;
      if (type == _BlockType.heading) {
        b.fontSize = 24;
        b.isBold = true;
      } else if (type == _BlockType.subheading) {
        b.fontSize = 19;
        b.isBold = true;
      } else if (type == _BlockType.body && b.fontSize > 18) {
        b.fontSize = 16;
        b.isBold = false;
      }
    });
  }

  Future<void> _saveNote({bool popAfterSave = true}) async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a note title first.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      _syncControllersToBlocks();

      final repo = ref.read(plannerRepositoryProvider);
      final profileId = ref.read(activeProfileIdProvider);
      final now = DateTime.now().toUtc();
      final encodedBody = _encodeNoteBlocks(_blocks);

      final note = widget.existing == null
          ? NoteItem(
              id: repo.newId('note'),
              profileId: profileId,
              subjectId: _subjectId,
              title: title,
              body: encodedBody,
              createdAt: now,
              updatedAt: now,
            )
          : widget.existing!.copyWith(
              subjectId: _subjectId,
              clearSubject: _subjectId == null,
              title: title,
              body: encodedBody,
              updatedAt: now,
            );

      await repo.upsertNote(note);
      if (mounted && popAfterSave) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final activeSubjects = widget.subjects.where((s) => !s.isArchived).toList();
    final subjectLabel = widget.subjects
            .where((s) => s.id == _subjectId)
            .map((s) => s.displayLabel)
            .firstOrNull ??
        'General';
    final active = _activeBlock;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          !_isEditing
              ? 'Note Preview'
              : (widget.existing == null ? 'New Note' : 'Edit Note'),
        ),
        actions: [
          if (widget.existing != null)
            IconButton(
              tooltip: 'Delete note',
              onPressed: () async {
                await ref.read(plannerRepositoryProvider).deleteNote(widget.existing!.id);
                if (context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(Icons.delete_outline),
            ),
          if (!_isEditing)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                onPressed: () => setState(() => _isEditing = true),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
            )
          else ...[
            IconButton(
              tooltip: 'Preview note',
              onPressed: () {
                _syncControllersToBlocks();
                setState(() {
                  _showColorPicker = false;
                  _isEditing = false;
                });
              },
              icon: const Icon(Icons.visibility_outlined),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton(
                onPressed: _saving ? null : () => _saveNote(),
                child: Text(_saving ? 'Saving…' : 'Save'),
              ),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // Main Full-Screen Scrollable Note Canvas
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                  children: _isEditing
                      ? [
                          // EDIT MODE: Subject Selector
                          DropdownButtonFormField<String?>(
                            initialValue:
                                activeSubjects.any((s) => s.id == _subjectId) ? _subjectId : null,
                            decoration: const InputDecoration(
                              labelText: 'Subject',
                              prefixIcon: Icon(Icons.menu_book_outlined),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(value: null, child: Text('General')),
                              for (final s in activeSubjects)
                                DropdownMenuItem<String?>(
                                  value: s.id,
                                  child: Text(s.displayLabel),
                                ),
                            ],
                            onChanged: (v) => setState(() => _subjectId = v),
                          ),
                          const SizedBox(height: 16),

                          // EDIT MODE: Note Title
                          TextField(
                            controller: _titleCtrl,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Note title…',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          Divider(height: 24, color: colors.outlineVariant),

                          // EDIT MODE: Rich Formatted Blocks
                          for (var i = 0; i < _blocks.length; i++) _buildEditBlockItem(i, colors),

                          const SizedBox(height: 16),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: () => _insertNewBlock(type: _BlockType.body),
                              icon: const Icon(Icons.add),
                              label: const Text('Add new line / section'),
                            ),
                          ),
                        ]
                      : [
                          // PREVIEW MODE: Clean Subject Chip + Title
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Chip(
                              avatar: Icon(
                                Icons.menu_book_outlined,
                                size: 16,
                                color: colors.primary,
                              ),
                              label: Text(subjectLabel),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SelectableText(
                            _titleCtrl.text.trim().isEmpty ? 'Untitled Note' : _titleCtrl.text.trim(),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Divider(height: 28, color: colors.outlineVariant),

                          // PREVIEW MODE: Clean Formatted Blocks
                          for (var i = 0; i < _blocks.length; i++) _buildPreviewBlockItem(i, colors),
                        ],
                ),
              ),
            ),
          ),

          // Color Picker Strip (Only in Edit Mode)
          if (_isEditing && _showColorPicker)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Text color:  ', style: TextStyle(fontWeight: FontWeight.w600)),
                  for (final hex in _colorPalette)
                    GestureDetector(
                      onTap: () => setState(() {
                        active.colorValue = hex;
                        _showColorPicker = false;
                      }),
                      child: Container(
                        width: 28,
                        height: 28,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hex == null ? colors.onSurface : Color(hex),
                          border: Border.all(
                            color: active.colorValue == hex ? colors.primary : colors.outlineVariant,
                            width: active.colorValue == hex ? 3 : 1,
                          ),
                        ),
                        child: active.colorValue == hex
                            ? const Icon(Icons.check, size: 15, color: Colors.white)
                            : null,
                      ),
                    ),
                ],
              ),
            ),

          // Bottom Formatting Toolbar (Only in Edit Mode)
          if (_isEditing)
            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  border: Border(top: BorderSide(color: colors.outlineVariant)),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _ToolbarChip(
                        label: 'H1',
                        selected: active.type == _BlockType.heading,
                        onTap: () => _applyBlockType(_BlockType.heading),
                      ),
                      _ToolbarChip(
                        label: 'H2',
                        selected: active.type == _BlockType.subheading,
                        onTap: () => _applyBlockType(_BlockType.subheading),
                      ),
                      _ToolbarChip(
                        label: 'Normal',
                        selected: active.type == _BlockType.body,
                        onTap: () => _applyBlockType(_BlockType.body),
                      ),
                      _ToolbarIcon(
                        tooltip: 'Bold',
                        icon: Icons.format_bold,
                        selected: active.isBold,
                        onTap: () => setState(() => active.isBold = !active.isBold),
                      ),
                      _ToolbarIcon(
                        tooltip: 'Italic',
                        icon: Icons.format_italic,
                        selected: active.isItalic,
                        onTap: () => setState(() => active.isItalic = !active.isItalic),
                      ),
                      _toolbarDivider(colors),
                      _ToolbarIcon(
                        tooltip: 'Decrease font size',
                        icon: Icons.text_decrease,
                        selected: false,
                        onTap: () => setState(
                          () => active.fontSize = (active.fontSize - 2).clamp(12, 34),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          '${active.fontSize.round()}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                      _ToolbarIcon(
                        tooltip: 'Increase font size',
                        icon: Icons.text_increase,
                        selected: false,
                        onTap: () => setState(
                          () => active.fontSize = (active.fontSize + 2).clamp(12, 34),
                        ),
                      ),
                      _toolbarDivider(colors),
                      _ToolbarIcon(
                        tooltip: 'Text color',
                        icon: Icons.format_color_text,
                        selected: _showColorPicker || active.colorValue != null,
                        iconColor: active.colorValue != null ? Color(active.colorValue!) : null,
                        onTap: () => setState(() => _showColorPicker = !_showColorPicker),
                      ),
                      _ToolbarIcon(
                        tooltip: 'Bullet list',
                        icon: Icons.format_list_bulleted,
                        selected: active.type == _BlockType.bullet,
                        onTap: () => _applyBlockType(
                          active.type == _BlockType.bullet ? _BlockType.body : _BlockType.bullet,
                        ),
                      ),
                      _ToolbarIcon(
                        tooltip: 'Checklist',
                        icon: Icons.check_box_outlined,
                        selected: active.type == _BlockType.checklist,
                        onTap: () => _applyBlockType(
                          active.type == _BlockType.checklist
                              ? _BlockType.body
                              : _BlockType.checklist,
                        ),
                      ),
                      _ToolbarIcon(
                        tooltip: 'Align text',
                        icon: active.align == TextAlign.center
                            ? Icons.format_align_center
                            : active.align == TextAlign.end
                                ? Icons.format_align_right
                                : Icons.format_align_left,
                        selected: active.align != TextAlign.start,
                        onTap: () => setState(() {
                          active.align = switch (active.align) {
                            TextAlign.start => TextAlign.center,
                            TextAlign.center => TextAlign.end,
                            _ => TextAlign.start,
                          };
                        }),
                      ),
                      _toolbarDivider(colors),
                      _ToolbarIcon(
                        tooltip: 'Add new block below',
                        icon: Icons.add_box_outlined,
                        selected: false,
                        onTap: () => _insertNewBlock(type: _BlockType.body),
                      ),
                      _ToolbarIcon(
                        tooltip: 'Remove current block',
                        icon: Icons.backspace_outlined,
                        selected: false,
                        onTap: _deleteActiveBlock,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _toolbarDivider(ColorScheme colors) {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: colors.outlineVariant,
    );
  }

  TextStyle _styleForBlock(_NoteBlock block, ColorScheme colors) {
    final textColor = block.colorValue != null ? Color(block.colorValue!) : colors.onSurface;
    return TextStyle(
      fontSize: block.fontSize,
      fontWeight: block.isBold ? FontWeight.w700 : FontWeight.w400,
      fontStyle: block.isItalic ? FontStyle.italic : FontStyle.normal,
      color: block.type == _BlockType.checklist && block.checked
          ? colors.onSurfaceVariant
          : textColor,
      decoration: block.type == _BlockType.checklist && block.checked
          ? TextDecoration.lineThrough
          : null,
      height: 1.45,
    );
  }

  Widget _buildPreviewBlockItem(int index, ColorScheme colors) {
    final block = _blocks[index];
    if (block.text.trim().isEmpty) {
      return const SizedBox(height: 8);
    }

    final textStyle = _styleForBlock(block, colors);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (block.type == _BlockType.bullet)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 10),
              child: Text(
                '•',
                style: TextStyle(
                  fontSize: block.fontSize + 2,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
            )
          else if (block.type == _BlockType.checklist)
            Checkbox(
              value: block.checked,
              onChanged: (val) async {
                setState(() => block.checked = val ?? false);
                if (widget.existing != null) {
                  await _saveNote(popAfterSave: false);
                }
              },
            ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: block.type == _BlockType.checklist ? 10 : 0),
              child: SelectableText(
                block.text,
                textAlign: block.align,
                style: textStyle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditBlockItem(int index, ColorScheme colors) {
    final block = _blocks[index];
    final isActive = index == _activeIndex;
    final textStyle = _styleForBlock(block, colors);

    final hint = switch (block.type) {
      _BlockType.heading => 'Heading…',
      _BlockType.subheading => 'Subheading…',
      _BlockType.bullet => 'List item…',
      _BlockType.checklist => 'Checklist item…',
      _BlockType.body => 'Start typing your note…',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isActive ? colors.surfaceContainer.withValues(alpha: 0.45) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (block.type == _BlockType.bullet)
            Padding(
              padding: const EdgeInsets.only(top: 10, right: 8),
              child: Text(
                '•',
                style: TextStyle(
                  fontSize: block.fontSize + 2,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
            )
          else if (block.type == _BlockType.checklist)
            Checkbox(
              value: block.checked,
              onChanged: (val) => setState(() => block.checked = val ?? false),
            ),
          Expanded(
            child: TextField(
              controller: _controllers[index],
              focusNode: _focusNodes[index],
              maxLines: null,
              textAlign: block.align,
              style: textStyle,
              onTap: () => setState(() => _activeIndex = index),
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolbarChip extends StatelessWidget {
  const _ToolbarChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? colors.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? colors.onPrimaryContainer : colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarIcon extends StatelessWidget {
  const _ToolbarIcon({
    required this.tooltip,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.iconColor,
  });

  final String tooltip;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected ? colors.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 20,
            color: iconColor ?? (selected ? colors.onPrimaryContainer : colors.onSurface),
          ),
        ),
      ),
    );
  }
}