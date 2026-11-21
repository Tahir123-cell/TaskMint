class StudyPlanBlock {
  const StudyPlanBlock({
    required this.taskId,
    required this.taskTitle,
    this.subjectId,
    required this.scheduledStart,
    required this.durationMinutes,
    required this.reason,
  });

  final String taskId;
  final String taskTitle;
  final String? subjectId;
  final DateTime scheduledStart;
  final int durationMinutes;
  final String reason;

  StudyPlanBlock copyWith({
    String? taskId,
    String? taskTitle,
    String? subjectId,
    DateTime? scheduledStart,
    int? durationMinutes,
    String? reason,
  }) {
    return StudyPlanBlock(
      taskId: taskId ?? this.taskId,
      taskTitle: taskTitle ?? this.taskTitle,
      subjectId: subjectId ?? this.subjectId,
      scheduledStart: scheduledStart ?? this.scheduledStart,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      reason: reason ?? this.reason,
    );
  }
}

class StudyPlanResult {
  const StudyPlanResult({
    required this.blocks,
    required this.usedOnlineAi,
    required this.providerLabel,
    this.fallbackNotice,
  });

  final List<StudyPlanBlock> blocks;
  final bool usedOnlineAi;
  final String providerLabel;
  final String? fallbackNotice;
}

abstract interface class StudyPlanGenerator {
  bool get isCloudConfigured;
  String get providerLabel;

  Future<List<StudyPlanBlock>> generatePlan({
    required List<dynamic> openTasks,
    required int dailyAvailableMinutes,
    required DateTime startDate,
  });
}
