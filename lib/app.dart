import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme/viril_theme.dart';
import 'core/widgets/particle_backdrop.dart';
import 'core/widgets/viril_splash_screen.dart';
import 'core/services/viril_audio_service.dart';
import 'core/localization/viril_localizations.dart';
import 'features/progress/achievements_screen.dart';

class VirilApp extends StatefulWidget {
  const VirilApp({super.key});

  @override
  State<VirilApp> createState() => _VirilAppState();
}

class _VirilAppState extends State<VirilApp> with WidgetsBindingObserver {
  final _language = VirilLocaleController.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    VirilAudioService.instance.initialize();
    _language.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    VirilAudioService.instance.handleLifecycle(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _language,
      builder: (context, _) => MaterialApp(
        title: 'Viril',
        debugShowCheckedModeBanner: false,
        theme: VirilTheme.dark,
        locale: _language.locale,
        supportedLocales: VirilLocaleController.supportedLocales,
        localizationsDelegates: const [
          VirilLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => ParticleBackdrop(
          child: AchievementNotificationHost(
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        home: const VirilSplashScreen(),
      ),
    );
  }
}
