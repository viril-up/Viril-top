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
  // Local progress and Supabase auth start together so the splash is never held
  // by network initialization, while profile auth listeners are attached only
  // after Supabase has restored the saved session.
  final localProgress = VirilStore.instance.initialize();
  final supabase = SupabaseService.initialize();

  try {
    await localProgress;
  } catch (error, stackTrace) {
    debugPrint('Viril local progress initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  try {
    await supabase;
  } catch (error, stackTrace) {
    debugPrint('Supabase initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  try {
    await ProfileStore.instance.initialize();
  } catch (error, stackTrace) {
    debugPrint('Viril profile initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  try {
    await ReferralService.instance.initialize();
  } catch (error, stackTrace) {
    debugPrint('Referral link initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
