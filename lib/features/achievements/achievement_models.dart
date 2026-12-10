import 'package:flutter/foundation.dart';

/// Local-only writing statistics shown on the achievements screen.
@immutable
class AchievementStats {
  const AchievementStats({
    required this.notes,
    required this.words,
    required this.activeDays,
    required this.drawings,
    required this.shares,
    required this.invites,
    required this.currentStreak,
    required this.longestStreak,
  });

  final int notes;
  final int words;
  final int activeDays;
  final int drawings;
  final int shares;
  final int invites;
  final int currentStreak;
  final int longestStreak;
}

/// One medal tier. Progress is clamped for display by the UI.
@immutable
class AchievementMedal {
  const AchievementMedal({
    required this.key,
    required this.goal,
    required this.progress,
    this.unlockedAt,
  });

  final String key;
  final int goal;
  final int progress;
  final DateTime? unlockedAt;

  bool get unlocked => progress >= goal || unlockedAt != null;

  double get fraction => goal <= 0 ? 0 : (progress / goal).clamp(0.0, 1.0);
}

@immutable
class AchievementOverview {
  const AchievementOverview({required this.stats, required this.medals});

  final AchievementStats stats;
  final List<AchievementMedal> medals;
}
