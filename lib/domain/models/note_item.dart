class NoteItem {
  const NoteItem({
    required this.id,
    required this.profileId,
    this.subjectId,
    this.taskId,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String profileId;
  final String? subjectId;
  final String? taskId;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime updatedAt;

  NoteItem copyWith({
    String? subjectId,
    bool clearSubject = false,
    String? taskId,
    String? title,
    String? body,
    DateTime? updatedAt,
  }) {
    return NoteItem(
      id: id,
      profileId: profileId,
      subjectId: clearSubject ? null : (subjectId ?? this.subjectId),
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'profileId': profileId,
        'subjectId': subjectId,
        'taskId': taskId,
        'title': title,
        'body': body,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory NoteItem.fromJson(Map<String, dynamic> json, {String? fallbackProfileId}) {
    final now = DateTime.now().toUtc();
    return NoteItem(
      id: json['id'] as String,
      profileId: (json['profileId'] as String?) ?? fallbackProfileId ?? 'guest',
      subjectId: json['subjectId'] as String?,
      taskId: json['taskId'] as String?,
      title: json['title'] as String,
      body: (json['body'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
