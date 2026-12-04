import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/subject.dart';

// ---------------------------------------------------------------------------
// Grading Scale Models (Default: HEC 4.0 Scale without A+)
// ---------------------------------------------------------------------------

class GradeRule {
  GradeRule({
    required this.letter,
    required this.minPercentage,
    required this.points,
    this.enabled = true,
  });

  String letter;
  double minPercentage;
  double points;
  bool enabled;
}

enum GradingPreset {
  hec4WithoutAPlus('HEC 4.0 (No A+)', 4.0),
  standard4WithAPlus('4.0 Scale (With A+)', 4.0),
  strict4WithAPlus('4.0 Scale (A+ = 4.0, A = 3.75)', 4.0),
  scale5('5.0 Scale (With A+)', 5.0);

  const GradingPreset(this.label, this.maxGpa);
  final String label;
  final double maxGpa;
}

List<GradeRule> _buildPresetRules(GradingPreset preset) {
  return switch (preset) {
    GradingPreset.hec4WithoutAPlus => [
        GradeRule(letter: 'A+', minPercentage: 90, points: 4.00, enabled: false),
        GradeRule(letter: 'A', minPercentage: 85, points: 4.00),
        GradeRule(letter: 'A-', minPercentage: 80, points: 3.66),
        GradeRule(letter: 'B+', minPercentage: 75, points: 3.33),
        GradeRule(letter: 'B', minPercentage: 70, points: 3.00),
        GradeRule(letter: 'B-', minPercentage: 65, points: 2.66),
        GradeRule(letter: 'C+', minPercentage: 61, points: 2.33),
        GradeRule(letter: 'C', minPercentage: 58, points: 2.00),
        GradeRule(letter: 'C-', minPercentage: 55, points: 1.66),
        GradeRule(letter: 'D', minPercentage: 50, points: 1.00),
        GradeRule(letter: 'F', minPercentage: 0, points: 0.00),
      ],
    GradingPreset.standard4WithAPlus => [
        GradeRule(letter: 'A+', minPercentage: 90, points: 4.00, enabled: true),
        GradeRule(letter: 'A', minPercentage: 85, points: 4.00),
        GradeRule(letter: 'A-', minPercentage: 80, points: 3.70),
        GradeRule(letter: 'B+', minPercentage: 75, points: 3.30),
        GradeRule(letter: 'B', minPercentage: 70, points: 3.00),
        GradeRule(letter: 'B-', minPercentage: 65, points: 2.70),
        GradeRule(letter: 'C+', minPercentage: 61, points: 2.30),
        GradeRule(letter: 'C', minPercentage: 58, points: 2.00),
        GradeRule(letter: 'D', minPercentage: 50, points: 1.00),
        GradeRule(letter: 'F', minPercentage: 0, points: 0.00),
      ],
    GradingPreset.strict4WithAPlus => [
        GradeRule(letter: 'A+', minPercentage: 90, points: 4.00, enabled: true),
        GradeRule(letter: 'A', minPercentage: 85, points: 3.75),
        GradeRule(letter: 'A-', minPercentage: 80, points: 3.50),
        GradeRule(letter: 'B+', minPercentage: 75, points: 3.25),
        GradeRule(letter: 'B', minPercentage: 70, points: 3.00),
        GradeRule(letter: 'B-', minPercentage: 65, points: 2.75),
        GradeRule(letter: 'C+', minPercentage: 60, points: 2.50),
        GradeRule(letter: 'C', minPercentage: 55, points: 2.00),
        GradeRule(letter: 'D', minPercentage: 50, points: 1.00),
        GradeRule(letter: 'F', minPercentage: 0, points: 0.00),
      ],
    GradingPreset.scale5 => [
        GradeRule(letter: 'A+', minPercentage: 95, points: 5.00, enabled: true),
        GradeRule(letter: 'A', minPercentage: 90, points: 4.75),
        GradeRule(letter: 'B+', minPercentage: 85, points: 4.50),
        GradeRule(letter: 'B', minPercentage: 80, points: 4.00),
        GradeRule(letter: 'C+', minPercentage: 75, points: 3.50),
        GradeRule(letter: 'C', minPercentage: 70, points: 3.00),
        GradeRule(letter: 'D+', minPercentage: 65, points: 2.50),
        GradeRule(letter: 'D', minPercentage: 60, points: 2.00),
        GradeRule(letter: 'F', minPercentage: 0, points: 0.00),
      ],
  };
}

// ---------------------------------------------------------------------------
// Dynamic Multi-Quiz / Multi-Assignment & Custom Weightage Models
// ---------------------------------------------------------------------------

class ScoreItem {
  ScoreItem({
    required this.id,
    required this.obtained,
    required this.total,
  });

  final String id;
  double obtained;
  double total;

  double get ratio => total <= 0 ? 0.0 : (obtained / total).clamp(0.0, 1.0);
  double get percentage => ratio * 100.0;
}

class CourseGpaEntry {
  CourseGpaEntry({
    required this.id,
    required this.title,
    this.creditHours = 3.0,
    this.selectedLetter = 'A',
    this.includeInGpa = true,
    this.useMarksBreakdown = false,
    this.isImportedSubject = false,
    this.midWeight = 30.0,
    this.finalWeight = 50.0,
    this.quizWeight = 10.0,
    this.assignmentWeight = 10.0,
    this.midObtained = 24.0,
    this.midTotal = 30.0,
    this.midPending = false,
    this.finalObtained = 40.0,
    this.finalTotal = 50.0,
    this.finalPending = false,
    this.dropLowestQuiz = false,
    this.dropLowestAssignment = false,
    List<ScoreItem>? quizzes,
    List<ScoreItem>? assignments,
  })  : quizzes = quizzes ??
            [
              ScoreItem(id: 'q1', obtained: 8.5, total: 10),
              ScoreItem(id: 'q2', obtained: 9.0, total: 10),
            ],
        assignments = assignments ??
            [
              ScoreItem(id: 'a1', obtained: 9.0, total: 10),
              ScoreItem(id: 'a2', obtained: 8.5, total: 10),
            ];

  final String id;
  String title;
  double creditHours;
  String selectedLetter;
  bool includeInGpa;
  bool useMarksBreakdown;
  final bool isImportedSubject;

  // User-controlled weightages (e.g. 30/50/10/10 or 40/40/10/10)
  double midWeight;
  double finalWeight;
  double quizWeight;
  double assignmentWeight;

  // Midterm & Final marks
  double midObtained;
  double midTotal;
  bool midPending;

  double finalObtained;
  double finalTotal;
  bool finalPending;

  // Dynamic lists of quizzes & assignments
  bool dropLowestQuiz;
  bool dropLowestAssignment;
  final List<ScoreItem> quizzes;
  final List<ScoreItem> assignments;

  double get totalWeight => midWeight + finalWeight + quizWeight + assignmentWeight;

  double get completedWeight {
    double sum = 0;
    if (!midPending) sum += midWeight;
    if (!finalPending) sum += finalWeight;
    if (quizzes.any((q) => q.total > 0)) sum += quizWeight;
    if (assignments.any((a) => a.total > 0)) sum += assignmentWeight;
    return sum;
  }

  double get midEarnedWeighted {
    if (midPending || midTotal <= 0) return 0.0;
    return ((midObtained / midTotal).clamp(0.0, 1.0)) * midWeight;
  }

  double get finalEarnedWeighted {
    if (finalPending || finalTotal <= 0) return 0.0;
    return ((finalObtained / finalTotal).clamp(0.0, 1.0)) * finalWeight;
  }

  double get quizAverageRatio {
    final valid = quizzes.where((q) => q.total > 0).toList();
    if (valid.isEmpty) return 0.0;
    final ratios = valid.map((q) => q.ratio).toList()..sort();
    if (dropLowestQuiz && ratios.length > 1) {
      ratios.removeAt(0);
    }
    return ratios.reduce((a, b) => a + b) / ratios.length;
  }

  double get quizAveragePercent => quizAverageRatio * 100.0;
  double get quizEarnedWeighted => quizAverageRatio * quizWeight;

  double get assignmentAverageRatio {
    final valid = assignments.where((a) => a.total > 0).toList();
    if (valid.isEmpty) return 0.0;
    final ratios = valid.map((a) => a.ratio).toList()..sort();
    if (dropLowestAssignment && ratios.length > 1) {
      ratios.removeAt(0);
    }
    return ratios.reduce((a, b) => a + b) / ratios.length;
  }

  double get assignmentAveragePercent => assignmentAverageRatio * 100.0;
  double get assignmentEarnedWeighted => assignmentAverageRatio * assignmentWeight;

  double get nonFinalEarnedPercent =>
      midEarnedWeighted + quizEarnedWeighted + assignmentEarnedWeighted;

  double get currentEarnedPercent => nonFinalEarnedPercent + finalEarnedWeighted;
}

// ---------------------------------------------------------------------------
// Session State Store (Default Unsynced — Only User-Added / Imported Courses)
// ---------------------------------------------------------------------------

class _GpaSessionStore {
  GradingPreset preset = GradingPreset.hec4WithoutAPlus;
  double maxGpa = 4.0;
  List<GradeRule> rules = _buildPresetRules(GradingPreset.hec4WithoutAPlus);

  final Map<String, CourseGpaEntry> entries = {};
  String? selectedMarksCourseId;
  String targetGradeLetter = 'A';

  double previousCgpa = 0.0;
  double previousCredits = 0.0;

  List<GradeRule> get activeRules {
    final enabled = rules.where((r) => r.enabled).toList();
    enabled.sort((a, b) => b.minPercentage.compareTo(a.minPercentage));
    return enabled;
  }

  GradeRule ruleForLetter(String letter) {
    final active = activeRules;
    return active.firstWhere(
      (r) => r.letter == letter,
      orElse: () => active.first,
    );
  }

  GradeRule ruleForPercentage(double percentage) {
    final active = activeRules;
    for (final rule in active) {
      if (percentage >= rule.minPercentage) return rule;
    }
    return active.last;
  }
}

final _gpaStore = _GpaSessionStore();

// ---------------------------------------------------------------------------
// Main GPA & Marks Calculator Screen
// ---------------------------------------------------------------------------

class GpaCalculatorScreen extends ConsumerStatefulWidget {
  const GpaCalculatorScreen({super.key});

  @override
  ConsumerState<GpaCalculatorScreen> createState() => _GpaCalculatorScreenState();
}

class _GpaCalculatorScreenState extends ConsumerState<GpaCalculatorScreen> {
  int _tabIndex = 0; // 0 = Quick GPA & CGPA, 1 = Dynamic Marks & Target
  late final TextEditingController _prevCgpaCtrl;
  late final TextEditingController _prevCreditsCtrl;

  @override
  void initState() {
    super.initState();
    _prevCgpaCtrl = TextEditingController(
      text: _gpaStore.previousCgpa > 0 ? _gpaStore.previousCgpa.toStringAsFixed(2) : '',
    );
    _prevCreditsCtrl = TextEditingController(
      text: _gpaStore.previousCredits > 0 ? _gpaStore.previousCredits.toStringAsFixed(0) : '',
    );
  }

  @override
  void dispose() {
    _prevCgpaCtrl.dispose();
    _prevCreditsCtrl.dispose();
    super.dispose();
  }

  double _pointsForEntry(CourseGpaEntry entry) {
    if (entry.useMarksBreakdown) {
      return _gpaStore.ruleForPercentage(entry.currentEarnedPercent).points;
    }
    return _gpaStore.ruleForLetter(entry.selectedLetter).points;
  }

  String _letterForEntry(CourseGpaEntry entry) {
    if (entry.useMarksBreakdown) {
      return _gpaStore.ruleForPercentage(entry.currentEarnedPercent).letter;
    }
    return _gpaStore.ruleForLetter(entry.selectedLetter).letter;
  }

  Iterable<CourseGpaEntry> get _includedEntries =>
      _gpaStore.entries.values.where((e) => e.includeInGpa);

  double get _semesterCredits =>
      _includedEntries.fold(0.0, (sum, e) => sum + e.creditHours);

  double get _semesterQualityPoints =>
      _includedEntries.fold(0.0, (sum, e) => sum + (e.creditHours * _pointsForEntry(e)));

  double get _semesterGpa {
    final credits = _semesterCredits;
    if (credits <= 0) return 0.0;
    return _semesterQualityPoints / credits;
  }

  double get _cumulativeCgpa {
    final prevCredits = _gpaStore.previousCredits;
    final prevPoints = _gpaStore.previousCgpa * prevCredits;
    final totalCredits = prevCredits + _semesterCredits;
    if (totalCredits <= 0) return 0.0;
    return (prevPoints + _semesterQualityPoints) / totalCredits;
  }

  String _standingLabel(double gpa) {
    if (_semesterCredits <= 0) return 'No Courses';
    final ratio = _gpaStore.maxGpa > 0 ? gpa / _gpaStore.maxGpa : 0;
    if (ratio >= 0.92) return "Dean's Honors";
    if (ratio >= 0.82) return 'Excellent';
    if (ratio >= 0.70) return 'Good Standing';
    if (ratio >= 0.50) return 'Satisfactory';
    return 'Needs Focus';
  }

  // -------------------------------------------------------------------------
  // Opt-in Subject Import Sheet (By default Subjects stay UNSYNCED!)
  // -------------------------------------------------------------------------
  Future<void> _showImportSubjectsSheet(List<Subject> subjects) async {
    final activeSubjects = subjects.where((s) => !s.isArchived).toList();
    if (activeSubjects.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No saved subjects found. Use "+ Add Course" to add manually.'),
        ),
      );
      return;
    }

    final selectedIds = <String>{
      for (final s in activeSubjects)
        if (_gpaStore.entries.containsKey(s.id)) s.id,
    };

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final colors = Theme.of(ctx).colorScheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Import Subjects to GPA',
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    TextButton(
                      onPressed: () {
                        setSheetState(() {
                          if (selectedIds.length == activeSubjects.length) {
                            selectedIds.clear();
                          } else {
                            selectedIds.addAll(activeSubjects.map((s) => s.id));
                          }
                        });
                      },
                      child: Text(
                        selectedIds.length == activeSubjects.length ? 'Clear All' : 'Select All',
                      ),
                    ),
                  ],
                ),
                Text(
                  'Subjects stay unsynced by default. Tick only the courses you want in GPA:',
                  style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final s in activeSubjects)
                        CheckboxListTile(
                          value: selectedIds.contains(s.id),
                          title: Text(
                            s.displayLabel,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: s.semester.isNotEmpty ? Text(s.semester) : null,
                          onChanged: (checked) {
                            setSheetState(() {
                              if (checked == true) {
                                selectedIds.add(s.id);
                              } else {
                                selectedIds.remove(s.id);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Sync ${selectedIds.length} Selected'),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (confirmed == true) {
      setState(() {
        // Remove imported subjects that were unchecked
        _gpaStore.entries.removeWhere(
          (id, entry) => entry.isImportedSubject && !selectedIds.contains(id),
        );
        // Add newly checked subjects
        for (final s in activeSubjects) {
          if (selectedIds.contains(s.id)) {
            if (_gpaStore.entries.containsKey(s.id)) {
              _gpaStore.entries[s.id]!.title = s.displayLabel;
            } else {
              _gpaStore.entries[s.id] = CourseGpaEntry(
                id: s.id,
                title: s.displayLabel,
                selectedLetter: _gpaStore.activeRules.first.letter,
                isImportedSubject: true,
              );
            }
          }
        }
        if (_gpaStore.entries.isNotEmpty &&
            (_gpaStore.selectedMarksCourseId == null ||
                !_gpaStore.entries.containsKey(_gpaStore.selectedMarksCourseId))) {
          _gpaStore.selectedMarksCourseId = _gpaStore.entries.keys.first;
        }
      });
    }
  }

  Future<void> _showAddCustomCourseDialog() async {
    final nameCtrl = TextEditingController();
    double credits = 3.0;
    double midW = 30.0;
    double finalW = 50.0;
    double quizW = 10.0;
    double assignW = 10.0;

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Course to Calculator'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Course Name',
                    hintText: 'e.g., Operating Systems',
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Credit Hours', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final cr in const [1.0, 2.0, 3.0, 4.0])
                      ChoiceChip(
                        label: Text('${cr.toInt()} Cr'),
                        selected: credits == cr,
                        onSelected: (_) => setDialogState(() => credits = cr),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Weightage Split (Mids / Final / Quiz / Assign)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('30 / 50 / 10 / 10'),
                      selected: midW == 30 && finalW == 50,
                      onSelected: (_) => setDialogState(() {
                        midW = 30;
                        finalW = 50;
                        quizW = 10;
                        assignW = 10;
                      }),
                    ),
                    ChoiceChip(
                      label: const Text('40 / 40 / 10 / 10'),
                      selected: midW == 40 && finalW == 40,
                      onSelected: (_) => setDialogState(() {
                        midW = 40;
                        finalW = 40;
                        quizW = 10;
                        assignW = 10;
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (added == true && nameCtrl.text.trim().isNotEmpty) {
      final id = 'course_${DateTime.now().microsecondsSinceEpoch}';
      setState(() {
        _gpaStore.entries[id] = CourseGpaEntry(
          id: id,
          title: nameCtrl.text.trim(),
          creditHours: credits,
          selectedLetter: _gpaStore.activeRules.first.letter,
          midWeight: midW,
          midTotal: midW,
          finalWeight: finalW,
          finalTotal: finalW,
          quizWeight: quizW,
          assignmentWeight: assignW,
        );
        _gpaStore.selectedMarksCourseId = id;
      });
    }
    nameCtrl.dispose();
  }

  Future<void> _openGradingScaleSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final colors = Theme.of(ctx).colorScheme;
          final aPlusRule = _gpaStore.rules.where((r) => r.letter == 'A+').firstOrNull;

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.85,
            maxChildSize: 0.95,
            minChildSize: 0.5,
            builder: (_, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: colors.outlineVariant,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Text(
                  'University Grading Scale',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose a preset or customize grade points & minimum percentages for your university.',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                const Text('Quick University Presets', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in GradingPreset.values)
                      ChoiceChip(
                        label: Text(preset.label),
                        selected: _gpaStore.preset == preset,
                        onSelected: (_) {
                          setSheetState(() {
                            _gpaStore.preset = preset;
                            _gpaStore.maxGpa = preset.maxGpa;
                            _gpaStore.rules = _buildPresetRules(preset);
                          });
                          setState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (aPlusRule != null)
                  Card(
                    child: SwitchListTile(
                      value: aPlusRule.enabled,
                      onChanged: (val) {
                        setSheetState(() {
                          aPlusRule.enabled = val;
                          if (!val) {
                            for (final entry in _gpaStore.entries.values) {
                              if (entry.selectedLetter == 'A+') {
                                entry.selectedLetter = 'A';
                              }
                            }
                          }
                        });
                        setState(() {});
                      },
                      title: const Text('Include A+ Grade'),
                      subtitle: Text(
                        aPlusRule.enabled
                            ? 'A+ is active (${aPlusRule.points.toStringAsFixed(2)} pts)'
                            : 'Disabled (HEC standard: A is top grade)',
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Grade Rules (Tap any row to edit)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      'Max: ${_gpaStore.maxGpa.toStringAsFixed(1)}',
                      style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final rule in _gpaStore.rules.where((r) => r.enabled))
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: colors.primaryContainer,
                        foregroundColor: colors.onPrimaryContainer,
                        child: Text(
                          rule.letter,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      title: Text('${rule.points.toStringAsFixed(2)} Grade Points'),
                      subtitle: Text('Minimum Score: ${rule.minPercentage.toStringAsFixed(0)}%'),
                      trailing: const Icon(Icons.edit_outlined, size: 20),
                      onTap: () async {
                        await _editSingleRuleDialog(rule);
                        setSheetState(() {});
                        setState(() {});
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _editSingleRuleDialog(GradeRule rule) async {
    final ptsCtrl = TextEditingController(text: rule.points.toStringAsFixed(2));
    final minCtrl = TextEditingController(text: rule.minPercentage.toStringAsFixed(0));

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit Grade "${rule.letter}"'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ptsCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Grade Points (e.g., 3.66 or 4.00)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: minCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Minimum Percentage (0 - 100)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final newPts = double.tryParse(ptsCtrl.text.trim());
      final newMin = double.tryParse(minCtrl.text.trim());
      if (newPts != null && newPts >= 0) {
        rule.points = newPts;
        if (newPts > _gpaStore.maxGpa) _gpaStore.maxGpa = newPts;
      }
      if (newMin != null) {
        rule.minPercentage = newMin.clamp(0.0, 100.0);
      }
    }
    ptsCtrl.dispose();
    minCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final subjects = ref.watch(subjectsProvider).asData?.value ?? const <Subject>[];
    final activeSubjectsCount = subjects.where((s) => !s.isArchived).length;

    final entries = _gpaStore.entries.values.toList();
    if (entries.isNotEmpty &&
        (_gpaStore.selectedMarksCourseId == null ||
            !_gpaStore.entries.containsKey(_gpaStore.selectedMarksCourseId))) {
      _gpaStore.selectedMarksCourseId = entries.first.id;
    }

    final semGpa = _semesterGpa;
    final cgpa = _cumulativeCgpa;

    return Scaffold(
      appBar: AppBar(
        title: const Text('GPA & Marks'),
        actions: [
          IconButton(
            tooltip: 'Import from Subjects',
            onPressed: () => _showImportSubjectsSheet(subjects),
            icon: Badge(
              isLabelVisible: activeSubjectsCount > 0,
              label: Text('$activeSubjectsCount'),
              child: const Icon(Icons.playlist_add_check_outlined),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: Icon(Icons.tune, size: 17, color: colors.primary),
              label: Text(
                _gpaStore.rules.any((r) => r.letter == 'A+' && r.enabled)
                    ? '${_gpaStore.maxGpa.toStringAsFixed(1)} · With A+'
                    : 'HEC ${_gpaStore.maxGpa.toStringAsFixed(1)}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
              onPressed: _openGradingScaleSheet,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                // -----------------------------------------------------------
                // 1. Live GPA & CGPA Hero Card
                // -----------------------------------------------------------
                Card(
                  color: colors.primaryContainer.withValues(alpha: 0.55),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Semester GPA',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        semGpa.toStringAsFixed(2),
                                        style: theme.textTheme.displaySmall?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: colors.primary,
                                        ),
                                      ),
                                      Text(
                                        ' / ${_gpaStore.maxGpa.toStringAsFixed(2)}',
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                _standingLabel(semGpa),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: _gpaStore.maxGpa > 0
                                ? (semGpa / _gpaStore.maxGpa).clamp(0.0, 1.0)
                                : 0,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _StatPill(
                              label: 'Current Credits',
                              value: _semesterCredits.toStringAsFixed(0),
                            ),
                            const SizedBox(width: 10),
                            _StatPill(
                              label: 'Overall CGPA',
                              value: cgpa.toStringAsFixed(2),
                            ),
                            const SizedBox(width: 10),
                            _StatPill(
                              label: 'Total Credits',
                              value: (_gpaStore.previousCredits + _semesterCredits)
                                  .toStringAsFixed(0),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // -----------------------------------------------------------
                // 2. Mode Switcher (Quick Grade vs Dynamic Marks & Target)
                // -----------------------------------------------------------
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(
                      value: 0,
                      icon: Icon(Icons.calculate_outlined),
                      label: Text('Quick GPA & CGPA'),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      icon: Icon(Icons.analytics_outlined),
                      label: Text('Marks & Final Target'),
                    ),
                  ],
                  selected: {_tabIndex},
                  onSelectionChanged: (sel) => setState(() => _tabIndex = sel.first),
                ),
                const SizedBox(height: 16),

                if (entries.isEmpty)
                  _buildEmptyUnsyncedState(theme, colors, subjects)
                else if (_tabIndex == 0)
                  ..._buildQuickGpaTab(entries, subjects, theme, colors)
                else
                  ..._buildMarksAndTargetTab(entries, theme, colors),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddCustomCourseDialog,
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Add Course'),
      ),
    );
  }

  Widget _buildEmptyUnsyncedState(
    ThemeData theme,
    ColorScheme colors,
    List<Subject> subjects,
  ) {
    final activeSubjects = subjects.where((s) => !s.isArchived).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: const Icon(Icons.tune),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Unsynced by Default',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Your Subjects tab stays separate until you choose. Add a course manually or import only the subjects you want to calculate.',
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _showAddCustomCourseDialog,
              icon: const Icon(Icons.add),
              label: const Text('Add Course Manually'),
            ),
            if (activeSubjects.isNotEmpty) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _showImportSubjectsSheet(subjects),
                icon: const Icon(Icons.playlist_add_check_outlined),
                label: Text('Import from Subjects (${activeSubjects.length} available)'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // TAB 1: Quick Grade & Overall CGPA
  // -------------------------------------------------------------------------
  List<Widget> _buildQuickGpaTab(
    List<CourseGpaEntry> entries,
    List<Subject> subjects,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final activeRules = _gpaStore.activeRules;
    final diff = _gpaStore.previousCgpa > 0 ? (_cumulativeCgpa - _gpaStore.previousCgpa) : 0.0;

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Calculator Courses (${entries.length})',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          TextButton.icon(
            onPressed: () => _showImportSubjectsSheet(subjects),
            icon: const Icon(Icons.playlist_add_check_outlined, size: 18),
            label: const Text('Import Subjects'),
          ),
        ],
      ),
      const SizedBox(height: 6),

      for (final entry in entries) ...[
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: entry.includeInGpa ? colors.onSurface : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (entry.useMarksBreakdown)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          'Marks (${entry.currentEarnedPercent.toStringAsFixed(1)}%)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.onSecondaryContainer,
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Remove from calculator',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() => _gpaStore.entries.remove(entry.id)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        initialValue: entry.creditHours,
                        decoration: const InputDecoration(
                          labelText: 'Credit Hours',
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: [
                          for (final cr in const [1.0, 2.0, 3.0, 4.0, 5.0])
                            DropdownMenuItem<double>(
                              value: cr,
                              child: Text('${cr.toInt()} Credit${cr > 1 ? 's' : ''}'),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => entry.creditHours = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: activeRules.any((r) => r.letter == _letterForEntry(entry))
                            ? _letterForEntry(entry)
                            : activeRules.first.letter,
                        decoration: const InputDecoration(
                          labelText: 'Grade',
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: [
                          for (final r in activeRules)
                            DropdownMenuItem<String>(
                              value: r.letter,
                              child: Text('${r.letter}  (${r.points.toStringAsFixed(2)})'),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              entry.includeInGpa = true;
                              entry.useMarksBreakdown = false;
                              entry.selectedLetter = v;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],

      const SizedBox(height: 14),

      // Overall CGPA Calculator Card
      Text(
        'Overall CGPA Calculator',
        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 4),
      Text(
        'Optional: Enter your previous record to see how this semester affects your total CGPA.',
        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
      ),
      const SizedBox(height: 10),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _prevCgpaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Previous CGPA',
                        hintText: 'e.g., 3.40',
                      ),
                      onChanged: (v) {
                        setState(() {
                          _gpaStore.previousCgpa =
                              (double.tryParse(v.trim()) ?? 0.0).clamp(0.0, _gpaStore.maxGpa);
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _prevCreditsCtrl,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Completed Credits',
                        hintText: 'e.g., 60',
                      ),
                      onChanged: (v) {
                        setState(() {
                          _gpaStore.previousCredits =
                              (double.tryParse(v.trim()) ?? 0.0).clamp(0.0, 300.0);
                        });
                      },
                    ),
                  ),
                ],
              ),
              if (_gpaStore.previousCredits > 0) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Projected New CGPA',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${_cumulativeCgpa.toStringAsFixed(2)} (${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(2)})',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: diff >= 0 ? colors.primary : colors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  // -------------------------------------------------------------------------
  // TAB 2: Fully Dynamic Marks (Custom Weightages + Multi-Quiz/Assignment Avg)
  // -------------------------------------------------------------------------
  List<Widget> _buildMarksAndTargetTab(
    List<CourseGpaEntry> entries,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final selected =
        _gpaStore.entries[_gpaStore.selectedMarksCourseId] ?? entries.first;
    final totalPct = selected.currentEarnedPercent;
    final projectedRule = _gpaStore.ruleForPercentage(totalPct);
    final weightSum = selected.totalWeight;

    // Target Predictor Math
    final activeRules = _gpaStore.activeRules.where((r) => r.points > 0).toList();
    if (!activeRules.any((r) => r.letter == _gpaStore.targetGradeLetter)) {
      _gpaStore.targetGradeLetter = activeRules.first.letter;
    }
    final targetRule = _gpaStore.ruleForLetter(_gpaStore.targetGradeLetter);
    final nonFinalEarned = selected.nonFinalEarnedPercent;

    return [
      // Course Selector Chips
      Text('Select Course', style: theme.textTheme.labelLarge),
      const SizedBox(height: 8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(e.title),
                  selected: e.id == selected.id,
                  onSelected: (_) => setState(() => _gpaStore.selectedMarksCourseId = e.id),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),

      // ---------------------------------------------------------------------
      // 1. Course Result & Weightage Distribution Setup Card
      // ---------------------------------------------------------------------
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selected.title,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total Score: ${totalPct.toStringAsFixed(1)}% / ${selected.completedWeight.toStringAsFixed(0)}% graded',
                          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          projectedRule.letter,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          '${projectedRule.points.toStringAsFixed(2)} GPA',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Weightage Setup Header + Presets
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Step 1: Set Weightages (%)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: weightSum.round() == 100
                          ? colors.primaryContainer
                          : colors.errorContainer,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      weightSum.round() == 100
                          ? 'Total: 100%'
                          : 'Total: ${weightSum.toStringAsFixed(0)}% (Need 100%)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: weightSum.round() == 100
                            ? colors.onPrimaryContainer
                            : colors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final preset in const [
                      ('30/50/10/10', 30.0, 50.0, 10.0, 10.0),
                      ('40/40/10/10', 40.0, 40.0, 10.0, 10.0),
                      ('25/50/12.5/12.5', 25.0, 50.0, 12.5, 12.5),
                      ('35/45/10/10', 35.0, 45.0, 10.0, 10.0),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ActionChip(
                          label: Text(preset.$1, style: const TextStyle(fontSize: 12)),
                          onPressed: () {
                            setState(() {
                              selected.midWeight = preset.$2;
                              selected.midTotal = preset.$2;
                              selected.finalWeight = preset.$3;
                              selected.finalTotal = preset.$3;
                              selected.quizWeight = preset.$4;
                              selected.assignmentWeight = preset.$5;
                              selected.useMarksBreakdown = true;
                            });
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // 4 Editable Weightage Inputs (Mids, Final, Quiz, Assignment)
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('${selected.id}_mw_${selected.midWeight}'),
                      initialValue: _fmtNum(selected.midWeight),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Mids %',
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      onChanged: (v) {
                        final val = double.tryParse(v.trim());
                        if (val != null && val >= 0) {
                          setState(() {
                            selected.midWeight = val;
                            selected.useMarksBreakdown = true;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('${selected.id}_fw_${selected.finalWeight}'),
                      initialValue: _fmtNum(selected.finalWeight),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Final %',
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      onChanged: (v) {
                        final val = double.tryParse(v.trim());
                        if (val != null && val >= 0) {
                          setState(() {
                            selected.finalWeight = val;
                            selected.useMarksBreakdown = true;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('${selected.id}_qw_${selected.quizWeight}'),
                      initialValue: _fmtNum(selected.quizWeight),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Quiz %',
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      onChanged: (v) {
                        final val = double.tryParse(v.trim());
                        if (val != null && val >= 0) {
                          setState(() {
                            selected.quizWeight = val;
                            selected.useMarksBreakdown = true;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('${selected.id}_aw_${selected.assignmentWeight}'),
                      initialValue: _fmtNum(selected.assignmentWeight),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Assign %',
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      onChanged: (v) {
                        final val = double.tryParse(v.trim());
                        if (val != null && val >= 0) {
                          setState(() {
                            selected.assignmentWeight = val;
                            selected.useMarksBreakdown = true;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),

              if (entries.length > 1) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        for (final other in entries) {
                          other.midWeight = selected.midWeight;
                          other.finalWeight = selected.finalWeight;
                          other.quizWeight = selected.quizWeight;
                          other.assignmentWeight = selected.assignmentWeight;
                        }
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Weightages applied to all courses in calculator.'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_all_outlined, size: 17),
                    label: const Text('Apply weights to all courses'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),

      // ---------------------------------------------------------------------
      // 2. Dynamic Quizzes Card (+ Add Quiz & Automatic Average Calculation)
      // ---------------------------------------------------------------------
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quizzes (${_fmtNum(selected.quizWeight)}% weight)',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        Text(
                          'Avg: ${selected.quizAveragePercent.toStringAsFixed(1)}% across ${selected.quizzes.length} ${selected.quizzes.length == 1 ? 'quiz' : 'quizzes'}',
                          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '+${selected.quizEarnedWeighted.toStringAsFixed(2)} / ${_fmtNum(selected.quizWeight)}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < selected.quizzes.length; i++) ...[
                _ScoreItemRow(
                  key: ValueKey('${selected.id}_quiz_${selected.quizzes[i].id}'),
                  label: 'Quiz ${i + 1}',
                  item: selected.quizzes[i],
                  canDelete: selected.quizzes.length > 1,
                  onChanged: () => setState(() {
                    selected.includeInGpa = true;
                    selected.useMarksBreakdown = true;
                  }),
                  onDelete: () => setState(() {
                    selected.quizzes.removeAt(i);
                    selected.useMarksBreakdown = true;
                  }),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      final lastTotal = selected.quizzes.isNotEmpty
                          ? selected.quizzes.last.total
                          : 10.0;
                      setState(() {
                        selected.quizzes.add(ScoreItem(
                          id: 'q_${DateTime.now().microsecondsSinceEpoch}',
                          obtained: 0,
                          total: lastTotal,
                        ));
                        selected.useMarksBreakdown = true;
                      });
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Quiz'),
                  ),
                  if (selected.quizzes.length > 1)
                    Row(
                      children: [
                        Checkbox(
                          value: selected.dropLowestQuiz,
                          onChanged: (v) => setState(() {
                            selected.dropLowestQuiz = v ?? false;
                            selected.useMarksBreakdown = true;
                          }),
                        ),
                        const Text('Drop lowest', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),

      // ---------------------------------------------------------------------
      // 3. Dynamic Assignments Card (+ Add Assignment & Automatic Average)
      // ---------------------------------------------------------------------
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assignments (${_fmtNum(selected.assignmentWeight)}% weight)',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        Text(
                          'Avg: ${selected.assignmentAveragePercent.toStringAsFixed(1)}% across ${selected.assignments.length} ${selected.assignments.length == 1 ? 'assignment' : 'assignments'}',
                          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '+${selected.assignmentEarnedWeighted.toStringAsFixed(2)} / ${_fmtNum(selected.assignmentWeight)}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < selected.assignments.length; i++) ...[
                _ScoreItemRow(
                  key: ValueKey('${selected.id}_assign_${selected.assignments[i].id}'),
                  label: 'Assign ${i + 1}',
                  item: selected.assignments[i],
                  canDelete: selected.assignments.length > 1,
                  onChanged: () => setState(() {
                    selected.includeInGpa = true;
                    selected.useMarksBreakdown = true;
                  }),
                  onDelete: () => setState(() {
                    selected.assignments.removeAt(i);
                    selected.useMarksBreakdown = true;
                  }),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      final lastTotal = selected.assignments.isNotEmpty
                          ? selected.assignments.last.total
                          : 10.0;
                      setState(() {
                        selected.assignments.add(ScoreItem(
                          id: 'a_${DateTime.now().microsecondsSinceEpoch}',
                          obtained: 0,
                          total: lastTotal,
                        ));
                        selected.useMarksBreakdown = true;
                      });
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Assignment'),
                  ),
                  if (selected.assignments.length > 1)
                    Row(
                      children: [
                        Checkbox(
                          value: selected.dropLowestAssignment,
                          onChanged: (v) => setState(() {
                            selected.dropLowestAssignment = v ?? false;
                            selected.useMarksBreakdown = true;
                          }),
                        ),
                        const Text('Drop lowest', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),

      // ---------------------------------------------------------------------
      // 4. Midterm Exam Card
      // ---------------------------------------------------------------------
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Midterm Exam (${_fmtNum(selected.midWeight)}% weight)',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                  Row(
                    children: [
                      Checkbox(
                        value: selected.midPending,
                        onChanged: (v) => setState(() {
                          selected.midPending = v ?? false;
                          selected.useMarksBreakdown = true;
                        }),
                      ),
                      const Text('Pending', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                  if (!selected.midPending)
                    Text(
                      '+${selected.midEarnedWeighted.toStringAsFixed(2)}%',
                      style: TextStyle(fontWeight: FontWeight.w700, color: colors.primary),
                    ),
                ],
              ),
              if (!selected.midPending) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('${selected.id}_mid_obt'),
                        initialValue: _fmtNum(selected.midObtained),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Obtained Marks',
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        onChanged: (v) {
                          final val = double.tryParse(v.trim());
                          if (val != null && val >= 0) {
                            setState(() {
                              selected.midObtained = val;
                              selected.includeInGpa = true;
                              selected.useMarksBreakdown = true;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('${selected.id}_mid_tot_${selected.midTotal}'),
                        initialValue: _fmtNum(selected.midTotal),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Total Marks',
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        onChanged: (v) {
                          final val = double.tryParse(v.trim());
                          if (val != null && val > 0) {
                            setState(() {
                              selected.midTotal = val;
                              selected.includeInGpa = true;
                              selected.useMarksBreakdown = true;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),

      // ---------------------------------------------------------------------
      // 5. Final Exam Card
      // ---------------------------------------------------------------------
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Final Exam (${_fmtNum(selected.finalWeight)}% weight)',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                  Row(
                    children: [
                      Checkbox(
                        value: selected.finalPending,
                        onChanged: (v) => setState(() {
                          selected.finalPending = v ?? false;
                          selected.useMarksBreakdown = true;
                        }),
                      ),
                      const Text('Not taken yet', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ],
              ),
              if (!selected.finalPending) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('${selected.id}_fin_obt'),
                        initialValue: _fmtNum(selected.finalObtained),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Obtained Marks',
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        onChanged: (v) {
                          final val = double.tryParse(v.trim());
                          if (val != null && val >= 0) {
                            setState(() {
                              selected.finalObtained = val;
                              selected.includeInGpa = true;
                              selected.useMarksBreakdown = true;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('${selected.id}_fin_tot_${selected.finalTotal}'),
                        initialValue: _fmtNum(selected.finalTotal),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Total Marks',
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        onChanged: (v) {
                          final val = double.tryParse(v.trim());
                          if (val != null && val > 0) {
                            setState(() {
                              selected.finalTotal = val;
                              selected.includeInGpa = true;
                              selected.useMarksBreakdown = true;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),

      // ---------------------------------------------------------------------
      // 6. Final Exam Target Predictor Card
      // ---------------------------------------------------------------------
      Card(
        color: colors.secondaryContainer.withValues(alpha: 0.45),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.flag_outlined, color: colors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Final Exam Target Predictor',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Based on your Quizzes, Assignments & Midterm (${nonFinalEarned.toStringAsFixed(1)}% earned so far):',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in activeRules.take(6))
                    ChoiceChip(
                      label: Text('Target ${r.letter} (${r.minPercentage.toInt()}%)'),
                      selected: _gpaStore.targetGradeLetter == r.letter,
                      onSelected: (_) => setState(() => _gpaStore.targetGradeLetter = r.letter),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _buildTargetResultBanner(
                colors: colors,
                targetRule: targetRule,
                nonFinalEarned: nonFinalEarned,
                course: selected,
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _buildTargetResultBanner({
    required ColorScheme colors,
    required GradeRule targetRule,
    required double nonFinalEarned,
    required CourseGpaEntry course,
  }) {
    final neededWeightedPct = targetRule.minPercentage - nonFinalEarned;
    final finalWeight = course.finalWeight;
    final finalTotal = course.finalTotal > 0 ? course.finalTotal : finalWeight;

    String message;
    Color accentColor = colors.primary;

    if (neededWeightedPct <= 0) {
      message =
          'Already secured! You already have ${nonFinalEarned.toStringAsFixed(1)}%, which meets ${targetRule.letter} (${targetRule.minPercentage.toInt()}%).';
    } else if (finalWeight <= 0 || neededWeightedPct > finalWeight) {
      message =
          'Target ${targetRule.letter} needs ${neededWeightedPct.toStringAsFixed(1)}% from Final, which exceeds the ${_fmtNum(finalWeight)}% Final weight. Select another target grade.';
      accentColor = colors.error;
    } else {
      final neededRatio = neededWeightedPct / finalWeight;
      final neededMarks = neededRatio * finalTotal;
      final neededPctOfFinal = neededRatio * 100;
      message =
          'You need ${neededMarks.toStringAsFixed(1)} / ${_fmtNum(finalTotal)} marks (${neededPctOfFinal.toStringAsFixed(0)}%) in your Final Exam to get ${targetRule.letter}.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.4)),
      ),
      child: Text(
        message,
        style: TextStyle(fontWeight: FontWeight.w600, color: accentColor, height: 1.4),
      ),
    );
  }
}

class _ScoreItemRow extends StatelessWidget {
  const _ScoreItemRow({
    super.key,
    required this.label,
    required this.item,
    required this.canDelete,
    required this.onChanged,
    required this.onDelete,
  });

  final String label;
  final ScoreItem item;
  final bool canDelete;
  final VoidCallback onChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
        Expanded(
          child: TextFormField(
            initialValue: _fmtNum(item.obtained),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Obtained',
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            onChanged: (v) {
              final val = double.tryParse(v.trim());
              if (val != null && val >= 0) {
                item.obtained = val;
                onChanged();
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextFormField(
            initialValue: _fmtNum(item.total),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Total',
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            onChanged: (v) {
              final val = double.tryParse(v.trim());
              if (val != null && val > 0) {
                item.total = val;
                onChanged();
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 46,
          child: Text(
            '${item.percentage.toStringAsFixed(0)}%',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: colors.primary,
            ),
          ),
        ),
        if (canDelete)
          IconButton(
            tooltip: 'Remove',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete_outline, size: 18, color: colors.error),
            onPressed: onDelete,
          ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

String _fmtNum(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(1);
}
