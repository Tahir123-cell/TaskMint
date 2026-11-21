import 'package:flutter/material.dart';

class UserPreferences {
  const UserPreferences({
    required this.profileId,
    this.themeMode = ThemeMode.system,
    this.dailyGoalMinutes = 50,
    this.weekStartDay = DateTime.monday,
    this.notificationsEnabled = true,
    this.aiConsentGiven = false,
    this.displayName = '',
    this.accountEmail,
  });

  final String profileId;
  final ThemeMode themeMode;
  final int dailyGoalMinutes;
  final int weekStartDay;
  final bool notificationsEnabled;
  final bool aiConsentGiven;
  final String displayName;
  final String? accountEmail;

  UserPreferences copyWith({
    ThemeMode? themeMode,
    int? dailyGoalMinutes,
    int? weekStartDay,
    bool? notificationsEnabled,
    bool? aiConsentGiven,
    String? displayName,
    String? accountEmail,
    bool clearAccountEmail = false,
  }) {
    return UserPreferences(
      profileId: profileId,
      themeMode: themeMode ?? this.themeMode,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      aiConsentGiven: aiConsentGiven ?? this.aiConsentGiven,
      displayName: displayName ?? this.displayName,
      accountEmail: clearAccountEmail ? null : (accountEmail ?? this.accountEmail),
    );
  }

  Map<String, dynamic> toJson() => {
        'profileId': profileId,
        'themeMode': themeMode.name,
        'dailyGoalMinutes': dailyGoalMinutes,
        'weekStartDay': weekStartDay,
        'notificationsEnabled': notificationsEnabled,
        'aiConsentGiven': aiConsentGiven,
        'displayName': displayName,
        'accountEmail': accountEmail,
      };

  factory UserPreferences.fromJson(Map<String, dynamic> json, {String? fallbackProfileId}) {
    final modeStr = json['themeMode'] as String?;
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == modeStr,
      orElse: () => ThemeMode.system,
    );
    return UserPreferences(
      profileId: (json['profileId'] as String?) ?? fallbackProfileId ?? 'guest',
      themeMode: mode,
      dailyGoalMinutes: (json['dailyGoalMinutes'] as num?)?.toInt() ?? 50,
      weekStartDay: (json['weekStartDay'] as num?)?.toInt() ?? DateTime.monday,
      notificationsEnabled: (json['notificationsEnabled'] as bool?) ?? true,
      aiConsentGiven: (json['aiConsentGiven'] as bool?) ?? false,
      displayName: (json['displayName'] as String?) ?? '',
      accountEmail: json['accountEmail'] as String?,
    );
  }
}
