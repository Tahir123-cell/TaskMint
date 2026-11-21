enum AcademicEventType {
  assignment('Assignment'),
  quiz('Quiz'),
  exam('Exam');

  const AcademicEventType(this.label);
  final String label;

  static AcademicEventType fromName(String? value) {
    return AcademicEventType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AcademicEventType.assignment,
    );
  }
}

enum AcademicEventStatus {
  notStarted('Not started'),
  inProgress('In progress'),
  completed('Submitted / Done');

  const AcademicEventStatus(this.label);
  final String label;

  static AcademicEventStatus fromName(String? value) {
    return AcademicEventStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AcademicEventStatus.notStarted,
    );
  }
}

class SyllabusTopic {
  const SyllabusTopic({required this.title, this.covered = false});

  final String title;
  final bool covered;

  SyllabusTopic copyWith({String? title, bool? covered}) =>
      SyllabusTopic(title: title ?? this.title, covered: covered ?? this.covered);

  Map<String, dynamic> toJson() => {'title': title, 'covered': covered};

  factory SyllabusTopic.fromJson(Map<String, dynamic> json) => SyllabusTopic(
        title: (json['title'] as String?) ?? '',
        covered: (json['covered'] as bool?) ?? false,
      );
}

class AcademicEvent {
  const AcademicEvent({
    required this.id,
    required this.profileId,
    this.subjectId,
    required this.type,
    required this.title,
    required this.startsAt,
    this.endsAt,
    this.location = '',
    this.gradeWeight = '',
    this.syllabusTopics = const [],
    this.status = AcademicEventStatus.notStarted,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String profileId;
  final String? subjectId;
  final AcademicEventType type;
  final String title;
  final DateTime startsAt;
  final DateTime? endsAt;
  final String location;
  final String gradeWeight;
  final List<SyllabusTopic> syllabusTopics;
  final AcademicEventStatus status;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  AcademicEvent copyWith({
    String? subjectId,
    AcademicEventType? type,
    String? title,
    DateTime? startsAt,
    DateTime? endsAt,
    String? location,
    String? gradeWeight,
    List<SyllabusTopic>? syllabusTopics,
    AcademicEventStatus? status,
    String? notes,
    DateTime? updatedAt,
  }) {
    return AcademicEvent(
      id: id,
      profileId: profileId,
      subjectId: subjectId ?? this.subjectId,
      type: type ?? this.type,
      title: title ?? this.title,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      location: location ?? this.location,
      gradeWeight: gradeWeight ?? this.gradeWeight,
      syllabusTopics: syllabusTopics ?? this.syllabusTopics,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'profileId': profileId,
        'subjectId': subjectId,
        'type': type.name,
        'title': title,
        'startsAt': startsAt.toUtc().toIso8601String(),
        'endsAt': endsAt?.toUtc().toIso8601String(),
        'location': location,
        'gradeWeight': gradeWeight,
        'syllabusTopics': syllabusTopics.map((e) => e.toJson()).toList(),
        'status': status.name,
        'notes': notes,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory AcademicEvent.fromJson(Map<String, dynamic> json, {String? fallbackProfileId}) {
    final now = DateTime.now().toUtc();
    return AcademicEvent(
      id: json['id'] as String,
      profileId: (json['profileId'] as String?) ?? fallbackProfileId ?? 'guest',
      subjectId: json['subjectId'] as String?,
      type: AcademicEventType.fromName(json['type'] as String?),
      title: json['title'] as String,
      startsAt: DateTime.tryParse(json['startsAt'] as String? ?? '') ?? now,
      endsAt: json['endsAt'] != null ? DateTime.tryParse(json['endsAt'] as String) : null,
      location: (json['location'] as String?) ?? '',
      gradeWeight: (json['gradeWeight'] as String?) ?? '',
      syllabusTopics: (json['syllabusTopics'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SyllabusTopic.fromJson)
          .toList(),
      status: AcademicEventStatus.fromName(json['status'] as String?),
      notes: (json['notes'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
