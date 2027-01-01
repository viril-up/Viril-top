import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viril/core/localization/viril_localizations.dart';
import 'package:viril/core/widgets/viril_shell.dart';

void main() {
  testWidgets('Viril shell displays Russian navigation', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ru'),
      supportedLocales: VirilLocaleController.supportedLocales,
      localizationsDelegates: const [VirilLocalizations.delegate, VirilMaterialLocalizationsDelegate(), VirilWidgetsLocalizationsDelegate(), VirilCupertinoLocalizationsDelegate()],
      home: const VirilShell(),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Главная'), findsOneWidget);
    expect(find.text('Развитие'), findsOneWidget);
    expect(find.text('Ресурсы'), findsOneWidget);
    expect(find.text('Прогресс'), findsOneWidget);
    expect(find.text('Профиль'), findsWidgets);
  });
}
