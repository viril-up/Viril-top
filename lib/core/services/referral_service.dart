import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/data/viril_store.dart';
import 'supabase_service.dart';

class ReferralService {
  ReferralService._();
  static final ReferralService instance = ReferralService._();

  static const _codeKey = 'viril.referral.code.v1';
  static const _clickedAtKey = 'viril.referral.clicked_at.v1';

  StreamSubscription<Uri>? _linkSubscription;
  bool _initialized = false;
  bool _claimInProgress = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (kIsWeb) {
      await _capture(Uri.base);
    }

    final links = AppLinks();
    _linkSubscription = links.uriLinkStream.listen(
      (uri) => _capture(uri),
      onError: (Object error) {
        debugPrint('Viril referral link listener failed: $error');
      },
    );

    try {
      final initialLink = await links.getInitialLink();
      if (initialLink != null) await _capture(initialLink);
    } catch (error) {
      debugPrint('Viril initial referral link could not be read: $error');
    }
  }

  Future<void> _capture(Uri uri) async {
    final rawCode = uri.queryParameters['ref'] ?? uri.queryParameters['referrer'];
    if (rawCode == null || !RegExp(r'^\d{1,4}$').hasMatch(rawCode)) return;

    final code = rawCode.padLeft(4, '0');
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_codeKey) == code && prefs.getString(_clickedAtKey) != null) {
      return;
    }

    await prefs.setString(_codeKey, code);
    await prefs.setString(_clickedAtKey, DateTime.now().toUtc().toIso8601String());
  }

  Future<void> claimForCurrentUser() async {
    if (_claimInProgress || !SupabaseService.isInitialized) return;
    final client = SupabaseService.client;
    final user = client.auth.currentUser;
    if (user == null || user.isAnonymous) return;

    _claimInProgress = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_codeKey);
      final clickedAt = prefs.getString(_clickedAtKey);

      if (code != null && clickedAt != null) {
        try {
          final result = await client.rpc('viril_claim_referral', params: {
            'p_referrer_public_id': code,
            'p_clicked_at': DateTime.parse(clickedAt).toUtc().toIso8601String(),
          });
          final reward = (result as num?)?.toInt() ?? 0;
          if (reward > 0) await VirilStore.instance.addVcoins(reward);
          await prefs.remove(_codeKey);
          await prefs.remove(_clickedAtKey);
        } catch (error) {
          // Keep the attribution locally so a temporary network or migration
          // issue can be retried after the next successful sign-in.
          debugPrint('Viril referral claim failed: $error');
        }
      }

      try {
        final pending = await client.rpc('viril_claim_pending_referral_rewards');
        final reward = (pending as num?)?.toInt() ?? 0;
        if (reward > 0) await VirilStore.instance.addVcoins(reward);
      } catch (error) {
        debugPrint('Viril pending referral reward claim failed: $error');
      }
    } finally {
      _claimInProgress = false;
    }
  }

  Future<void> dispose() async {
    await _linkSubscription?.cancel();
    _linkSubscription = null;
    _initialized = false;
  }
}
