class TimetableEntry {
  const TimetableEntry({
    required this.id,
    required this.profileId,
    required this.subjectId,
    required this.weekday, // 1 = Monday .. 7 = Sunday
    required this.startMinutes, // minutes since midnight
    required this.endMinutes,
    this.location = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String profileId;
  final String subjectId;
  final int weekday;
  final int startMinutes;
  final int endMinutes;
  final String location;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get formattedRange => '${formatMinutes(startMinutes)}–${formatMinutes(endMinutes)}';

  static String formatMinutes(int totalMinutes) {
    final hour24 = (totalMinutes ~/ 60) % 24;
    final minute = totalMinutes % 60;
    final suffix = hour24 >= 12 ? 'pm' : 'am';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final mm = minute.toString().padLeft(2, '0');
    return '$hour12:$mm $suffix';
  }

  static String weekdayName(int weekday) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[(weekday - 1).clamp(0, 6)];
  }

  static String weekdayShort(int weekday) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[(weekday - 1).clamp(0, 6)];
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'profileId': profileId,
        'subjectId': subjectId,
        'weekday': weekday,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'location': location,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory TimetableEntry.fromJson(Map<String, dynamic> json, {String? fallbackProfileId}) {
    final now = DateTime.now().toUtc();
    return TimetableEntry(
      id: json['id'] as String,
      profileId: (json['profileId'] as String?) ?? fallbackProfileId ?? 'guest',
      subjectId: json['subjectId'] as String,
      weekday: (json['weekday'] as num?)?.toInt() ?? 1,
      startMinutes: (json['startMinutes'] as num?)?.toInt() ?? 540,
      endMinutes: (json['endMinutes'] as num?)?.toInt() ?? 600,
      location: (json['location'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}

class FreeStudyGap {
  const FreeStudyGap({
    required this.weekday,
    required this.startMinutes,
    required this.endMinutes,
  });

  final int weekday;
  final int startMinutes;
  final int endMinutes;

  int get durationMinutes => endMinutes - startMinutes;

  String get formattedWindow =>
      '${TimetableEntry.formatMinutes(startMinutes)}–${TimetableEntry.formatMinutes(endMinutes)} · $durationMinutes min free';
}
