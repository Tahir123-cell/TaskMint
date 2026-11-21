class Subject {
  const Subject({
    required this.id,
    required this.profileId,
    required this.name,
    this.courseCode = '',
    this.semester = 'Fall 2026',
    this.colorHex = 0xFF175642,
    this.instructor = '',
    this.notes = '',
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String profileId;
  final String name;
  final String courseCode;
  final String semester;
  final int colorHex;
  final String instructor;
  final String notes;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayLabel => courseCode.isEmpty ? name : '$courseCode · $name';

  Subject copyWith({
    String? name,
    String? courseCode,
    String? semester,
    int? colorHex,
    String? instructor,
    String? notes,
    bool? isArchived,
    DateTime? updatedAt,
  }) {
    return Subject(
      id: id,
      profileId: profileId,
      name: name ?? this.name,
      courseCode: courseCode ?? this.courseCode,
      semester: semester ?? this.semester,
      colorHex: colorHex ?? this.colorHex,
      instructor: instructor ?? this.instructor,
      notes: notes ?? this.notes,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'profileId': profileId,
        'name': name,
        'courseCode': courseCode,
        'semester': semester,
        'colorHex': colorHex,
        'instructor': instructor,
        'notes': notes,
        'isArchived': isArchived,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory Subject.fromJson(Map<String, dynamic> json, {String? fallbackProfileId}) {
    final now = DateTime.now().toUtc();
    return Subject(
      id: json['id'] as String,
      profileId: (json['profileId'] as String?) ?? fallbackProfileId ?? 'guest',
      name: json['name'] as String,
      courseCode: (json['courseCode'] as String?) ?? '',
      semester: (json['semester'] as String?) ?? 'Fall 2026',
      colorHex: (json['colorHex'] as num?)?.toInt() ?? 0xFF175642,
      instructor: (json['instructor'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      isArchived: (json['isArchived'] as bool?) ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
