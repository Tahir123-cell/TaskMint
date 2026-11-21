enum FocusProtocolMode {
  classic('Classic 25/5', 25, 5),
  deepFlow('Deep Flow 50/10', 50, 10),
  continuous('Continuous 45m', 45, 0);

  const FocusProtocolMode(this.label, this.focusMinutes, this.breakMinutes);
  final String label;
  final int focusMinutes;
  final int breakMinutes;

  static FocusProtocolMode fromName(String? value) {
    return FocusProtocolMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => FocusProtocolMode.classic,
    );
  }
}

enum StudySessionStatus {
  planned,
  completed,
  cancelled;

  static StudySessionStatus fromName(String? value) {
    return StudySessionStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => StudySessionStatus.completed,
    );
  }
}

class StudySession {
  const StudySession({
    required this.id,
    required this.profileId,
    this.subjectId,
    this.taskId,
    required this.mode,
    required this.plannedMinutes,
    required this.actualMinutes,
    required this.status,
    required this.startedAt,
    this.completedAt,
    required this.createdAt,
  });

  final String id;
  final String profileId;
  final String? subjectId;
  final String? taskId;
  final FocusProtocolMode mode;
  final int plannedMinutes;
  final int actualMinutes;
  final StudySessionStatus status;
  final DateTime startedAt;
  final DateTime? completedAt;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'profileId': profileId,
        'subjectId': subjectId,
        'taskId': taskId,
        'mode': mode.name,
        'plannedMinutes': plannedMinutes,
        'actualMinutes': actualMinutes,
        'status': status.name,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'completedAt': completedAt?.toUtc().toIso8601String(),
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory StudySession.fromJson(Map<String, dynamic> json, {String? fallbackProfileId}) {
    final now = DateTime.now().toUtc();
    return StudySession(
      id: json['id'] as String,
      profileId: (json['profileId'] as String?) ?? fallbackProfileId ?? 'guest',
      subjectId: json['subjectId'] as String?,
      taskId: json['taskId'] as String?,
      mode: FocusProtocolMode.fromName(json['mode'] as String?),
      plannedMinutes: (json['plannedMinutes'] as num?)?.toInt() ?? 25,
      actualMinutes: (json['actualMinutes'] as num?)?.toInt() ?? 0,
      status: StudySessionStatus.fromName(json['status'] as String?),
      startedAt: DateTime.tryParse(json['startedAt'] as String? ?? '') ?? now,
      completedAt:
          json['completedAt'] != null ? DateTime.tryParse(json['completedAt'] as String) : null,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
    );
  }
}
