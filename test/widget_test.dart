import 'package:flutter_test/flutter_test.dart';
import 'dart:ui';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viril/app.dart';

void main() {
  testWidgets('Viril opens with five main sections', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(const VirilApp());

    // Wait for the splash screen to finish and the main shell to settle.
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Мои планы'), findsOneWidget);
    expect(find.text('Главная'), findsOneWidget);
    expect(find.text('Развитие'), findsOneWidget);
    expect(find.text('Ресурсы'), findsOneWidget);
    expect(find.text('Прогресс'), findsOneWidget);
    expect(find.text('Профиль'), findsWidgets);
  });
}
