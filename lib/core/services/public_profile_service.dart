import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/viril_store.dart';
import '../../features/goals/data/goal_store.dart';
import '../../features/habits/data/habit_store.dart';
import '../../features/profile/data/league_data.dart';
import 'supabase_service.dart';

class PublicProfileService {
  PublicProfileService._();

  static const _nameKey = 'viril.profile.name.v1';
  static const _bioKey = 'viril.profile.bio.v1';
  static const _avatarKey = 'viril.profile.avatar.v1';
  static const _frameKey = 'viril.profile.frame.v1';
  static bool _listenersAttached = false;
  static bool _publishing = false;
  static Timer? _publishTimer;

  static Future<void> publishCurrentUser() async {
    if (!SupabaseService.isInitialized) return;
    final client = SupabaseService.client;
    final user = client.auth.currentUser;
    if (user == null || user.isAnonymous || _publishing) return;

    _publishing = true;
    try {
      await Future.wait([
        VirilStore.instance.initialize(),
        GoalStore.instance.initialize(),
        HabitStore.instance.initialize(),
      ]);
      final prefs = await SharedPreferences.getInstance();
      final stats = VirilStore.instance;
      final goals = GoalStore.instance;
      final habits = HabitStore.instance;
      _attachListeners();
      final xp = stats.xp;
      final league = LeagueSystem.forXp(xp);
      final level = LeagueSystem.globalLevelForXp(xp);
      final achievements = _achievements(
        xp: xp,
        activeDays: stats.activeDaysCount,
        completedTasks: stats.completedCount,
        completedGoals: goals.completedGoals,
        completedSteps: goals.completedSteps,
        habitCompletions: habits.totalCompletions,
      );
      final metadata = user.userMetadata ?? const <String, dynamic>{};
      final metadataName = (metadata['full_name'] ?? metadata['name'] ?? '').toString();
      final savedName = prefs.getString(_nameKey);
      final nickname = ((savedName == null || savedName == 'Путник')
          ? metadataName.isNotEmpty ? metadataName : (savedName ?? 'Путник')
          : savedName).trim();

      await client.from('viril_public_profiles').upsert({
        'user_id': user.id,
        'nickname': nickname.isEmpty ? 'Путник' : nickname,
        'bio': prefs.getString(_bioKey) ?? 'Мой путь начинается сегодня.',
        'avatar_index': prefs.getInt(_avatarKey) ?? 0,
        'frame_index': prefs.getInt(_frameKey) ?? 0,
        'xp': xp,
        'level': level,
        'league_number': league.number,
        'league_name': league.name,
        'epoch_number': league.epochNumber,
        'epoch_name': league.epochName,
        'active_days': stats.activeDaysCount,
        'completed_tasks': stats.completedCount,
        'completed_goals': goals.completedGoals,
        'completed_steps': goals.completedSteps,
        'habit_completions': habits.totalCompletions,
        'achievement_count': achievements.length,
        'achievements': achievements,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (error) {
      // Public profile publishing must never interrupt local progress or messaging.
      debugPrint('Viril public profile sync skipped: $error');
    } finally {
      _publishing = false;
    }
  }

  static void _attachListeners() {
    if (_listenersAttached) return;
    VirilStore.instance.addListener(_schedulePublish);
    GoalStore.instance.addListener(_schedulePublish);
    HabitStore.instance.addListener(_schedulePublish);
    _listenersAttached = true;
  }

  static void _schedulePublish() {
    _publishTimer?.cancel();
    _publishTimer = Timer(const Duration(milliseconds: 900), publishCurrentUser);
  }

  static List<String> _achievements({
    required int xp,
    required int activeDays,
    required int completedTasks,
    required int completedGoals,
    required int completedSteps,
    required int habitCompletions,
  }) {
    final result = <String>[];
    if (xp >= 100) result.add('Первые 100 XP');
    if (xp >= 500) result.add('Первые 500 XP');
    if (xp >= 1000) result.add('Тысячник');
    if (xp >= 5000) result.add('Мастер опыта');
    if (activeDays >= 7) result.add('Неделя постоянства');
    if (activeDays >= 30) result.add('30 активных дней');
    if (completedTasks >= 5) result.add('Первые знания');
    if (completedTasks >= 25) result.add('Любознательность');
    if (completedTasks >= 100) result.add('Сотня выполненных дел');
    if (completedGoals >= 1) result.add('Первая цель');
    if (completedGoals >= 5) result.add('Стратег');
    if (completedSteps >= 25 && completedGoals >= 5) result.add('Архитектор планов');
    if (habitCompletions >= 10) result.add('Первые десять привычек');
    if (habitCompletions >= 150) result.add('Мастер привычек');
    if (xp >= 5000 && activeDays >= 90 && completedTasks >= 100 &&
        habitCompletions >= 150 && completedGoals >= 10) {
      result.add('Легенда Viril');
    }
    return result;
  }
}
