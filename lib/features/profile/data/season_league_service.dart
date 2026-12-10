import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/supabase_service.dart';

class SeasonLeagueService {
  SeasonLeagueService._();

  static Future<void> recordEvent({
    required String eventKey,
    required int xp,
    required bool isActive,
  }) async {
    if (!SupabaseService.isInitialized || xp < 1 || xp > 100) return;
    final client = SupabaseService.client;
    final user = client.auth.currentUser;
    if (user == null || user.isAnonymous) return;
    try {
      await client.rpc('viril_record_season_xp', params: {
        'p_event_key': eventKey,
        'p_xp': xp,
        'p_is_active': isActive,
      });
    } catch (error) {
      // The local XP remains authoritative for the personal progress screen.
      // A later event or leaderboard refresh can retry without breaking tasks.
      debugPrint('Viril seasonal XP sync failed: $error');
    }
  }

  static Future<List<Map<String, dynamic>>> loadLeaderboard() async {
    if (!SupabaseService.isInitialized) return <Map<String, dynamic>>[];
    final client = SupabaseService.client;
    final user = client.auth.currentUser;
    if (user == null || user.isAnonymous) return <Map<String, dynamic>>[];
    final rows = await client.rpc('viril_global_leaderboard');
    return (rows as List)
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  static Future<Map<String, dynamic>?> loadMyResult() async {
    if (!SupabaseService.isInitialized) return null;
    final client = SupabaseService.client;
    final user = client.auth.currentUser;
    if (user == null || user.isAnonymous) return null;
    final rows = await client.rpc('viril_my_season_result');
    if (rows is List && rows.isNotEmpty && rows.first is Map) {
      return Map<String, dynamic>.from(rows.first as Map);
    }
    return null;
  }

  static Future<int> claimSeasonRewards() async {
    if (!SupabaseService.isInitialized) return 0;
    final client = SupabaseService.client;
    final user = client.auth.currentUser;
    if (user == null || user.isAnonymous) return 0;
    try {
      final result = await client.rpc('viril_claim_season_rewards');
      return (result as num?)?.toInt() ?? 0;
    } catch (error) {
      debugPrint('Viril season reward claim failed: $error');
      return 0;
    }
  }
}
