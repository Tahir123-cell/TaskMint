enum TaskPriority {
  low('Low'),
  medium('Medium'),
  high('High'),
  urgent('Urgent');

  const TaskPriority(this.label);
  final String label;

  static TaskPriority fromName(String? value) {
    return TaskPriority.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TaskPriority.medium,
    );
  }
}

enum TaskStatus {
  open('Open'),
  inProgress('In progress'),
  completed('Completed');

  const TaskStatus(this.label);
  final String label;

  static TaskStatus fromName(String? value) {
    return TaskStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TaskStatus.open,
    );
  }
}

class SubtaskItem {
  const SubtaskItem({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final bool isCompleted;

  SubtaskItem copyWith({String? title, bool? isCompleted}) {
    return SubtaskItem(
      id: id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'isCompleted': isCompleted,
      };

  factory SubtaskItem.fromJson(Map<String, dynamic> json) {
    return SubtaskItem(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      isCompleted: (json['isCompleted'] as bool?) ?? false,
    );
  }
}

class TaskItem {
  const TaskItem({
    required this.id,
    required this.profileId,
    this.subjectId,
    required this.title,
    this.description = '',
    this.status = TaskStatus.open,
    this.priority = TaskPriority.medium,
    this.dueAt,
    this.tags = const [],
    this.subtasks = const [],
    this.reminderAt,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String profileId;
  final String? subjectId;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? dueAt;
  final List<String> tags;
  final List<SubtaskItem> subtasks;
  final DateTime? reminderAt;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted => status == TaskStatus.completed;

  bool isOverdue(DateTime now) {
    if (isCompleted || dueAt == null) return false;
    return dueAt!.isBefore(now);
  }

  bool isDueToday(DateTime now) {
    if (dueAt == null) return false;
    final d = dueAt!.toLocal();
    final n = now.toLocal();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  int get completedSubtasksCount =>
      subtasks.where((item) => item.isCompleted).length;

  double get subtaskProgress {
    if (subtasks.isEmpty) return isCompleted ? 1.0 : 0.0;
    return completedSubtasksCount / subtasks.length;
  }

  TaskItem copyWith({
    String? subjectId,
    bool clearSubject = false,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueAt,
    bool clearDueAt = false,
    List<String>? tags,
    List<SubtaskItem>? subtasks,
    DateTime? reminderAt,
    bool clearReminderAt = false,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? updatedAt,
  }) {
    return TaskItem(
      id: id,
      profileId: profileId,
      subjectId: clearSubject ? null : (subjectId ?? this.subjectId),
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      tags: tags ?? this.tags,
      subtasks: subtasks ?? this.subtasks,
      reminderAt: clearReminderAt ? null : (reminderAt ?? this.reminderAt),
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'profileId': profileId,
        'subjectId': subjectId,
        'title': title,
        'description': description,
        'status': status.name,
        'priority': priority.name,
        'dueAt': dueAt?.toUtc().toIso8601String(),
        'tags': tags,
        'subtasks': subtasks.map((e) => e.toJson()).toList(),
        'reminderAt': reminderAt?.toUtc().toIso8601String(),
        'completedAt': completedAt?.toUtc().toIso8601String(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory TaskItem.fromJson(Map<String, dynamic> json, {String? fallbackProfileId}) {
    final now = DateTime.now().toUtc();
    return TaskItem(
      id: json['id'] as String,
      profileId: (json['profileId'] as String?) ?? fallbackProfileId ?? 'guest',
      subjectId: json['subjectId'] as String?,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      status: TaskStatus.fromName(json['status'] as String?),
      priority: TaskPriority.fromName(json['priority'] as String?),
      dueAt: json['dueAt'] != null ? DateTime.tryParse(json['dueAt'] as String) : null,
      tags: (json['tags'] as List<dynamic>? ?? const []).map((e) => '$e').toList(),
      subtasks: (json['subtasks'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SubtaskItem.fromJson)
          .toList(),
      reminderAt:
          json['reminderAt'] != null ? DateTime.tryParse(json['reminderAt'] as String) : null,
      completedAt:
          json['completedAt'] != null ? DateTime.tryParse(json['completedAt'] as String) : null,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
