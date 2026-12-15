import 'dart:async';

import 'package:flutter/material.dart';
import 'app.dart';
import 'core/data/viril_store.dart';
import 'features/profile/data/profile_store.dart';
import 'core/services/supabase_service.dart';
import 'core/services/referral_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Render the local splash immediately; startup services initialize in the background.
  runApp(const VirilApp());
  unawaited(_initializeServices());
}

Future<void> _initializeServices() async {
  try {
    await VirilStore.instance.initialize();
  } catch (error, stackTrace) {
    debugPrint('Viril local progress initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  try {
    await ProfileStore.instance.initialize();
  } catch (error, stackTrace) {
    debugPrint('Viril profile initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  try {
    await SupabaseService.initialize();
  } catch (error, stackTrace) {
    debugPrint('Supabase initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  try {
    await ReferralService.instance.initialize();
  } catch (error, stackTrace) {
    debugPrint('Referral link initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
