import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../data/viril_store.dart';
import '../localization/viril_localizations.dart';
import '../theme/viril_colors.dart';
import 'viril_animated_stack.dart';
import 'viril_coin.dart';
import '../../features/home/home_screen.dart';
import '../../features/development/development_screen.dart';
import '../../features/resources/resources_screen.dart';
import '../../features/progress/progress_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/data/profile_store.dart';
import '../../features/profile/widgets/profile_avatar.dart';

class VirilShell extends StatefulWidget {
  const VirilShell({super.key});
  @override State<VirilShell> createState() => _VirilShellState();
}
class _VirilShellState extends State<VirilShell> {
  int _index = 0;
  late final List<Widget> _screens = [
    HomeScreen(onOpenProfile: _openProfile),
    const DevelopmentScreen(),
    const ResourcesScreen(),
    const ProgressScreen(),
    const ProfileScreen(),
  ];
  void _openProfile() => setState(() => _index = 4);
  static const _items = [
    (Icons.home_rounded, 'home'),
    (Icons.auto_awesome_rounded, 'development'),
    (Icons.menu_book_rounded, 'resources'),
    (Icons.insights_rounded, 'progress'),
    (Icons.person_rounded, 'profile'),
  ];
  @override void initState() { super.initState(); VirilStore.instance.initialize(); }
  @override Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    resizeToAvoidBottomInset: _index != 0,
    body: SafeArea(bottom: false, child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
      if (_index == 1 || _index == 3)
        SizedBox(height: 64, child: _header()),
      Expanded(child: VirilAnimatedStack(index: _index, children: _screens)),
    ])),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 9),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xB80A0D13),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: VirilColors.goldSoft.withValues(alpha: .28), width: .9),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: .30), blurRadius: 24, offset: const Offset(0, 8)),
                  BoxShadow(color: VirilColors.ice.withValues(alpha: .035), blurRadius: 12, spreadRadius: 1),
                ],
              ),
              child: NavigationBar(
                height: 68,
                selectedIndex: _index,
                backgroundColor: Colors.transparent,
                elevation: 0,
                indicatorColor: VirilColors.gold.withValues(alpha: .13),
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
                  fontSize: 10,
                  height: 1.0,
                  letterSpacing: -.25,
                  fontWeight: states.contains(WidgetState.selected) ? FontWeight.w900 : FontWeight.w800,
                  color: states.contains(WidgetState.selected) ? VirilColors.gold : VirilColors.text,
                )),
                onDestinationSelected: (value) => setState(() => _index = value),
                destinations: [
                  for (final item in _items)
                    NavigationDestination(
                      icon: Icon(item.$1, size: 22, color: VirilColors.ice),
                      selectedIcon: Icon(item.$1, size: 23, color: VirilColors.gold),
                      label: context.tr(item.$2),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Widget _header() {
    if (_index == 1) return Padding(
      padding: EdgeInsets.fromLTRB(22, 12, 22, 12),
      child: Align(alignment: Alignment.centerLeft, child: Text(context.tr('development'),
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: VirilColors.text))),
    );
    if (_index == 3) return Padding(
      padding: EdgeInsets.fromLTRB(22, 12, 22, 12),
      child: Align(alignment: Alignment.centerLeft, child: Text(context.tr('progress'),
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: VirilColors.text))),
    );
    return Padding(padding: const EdgeInsets.fromLTRB(22, 10, 22, 12), child: Row(children: [
      Container(width: 48, height: 48, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [VirilColors.navy, VirilColors.black, VirilColors.stone]),
        border: Border.all(color: VirilColors.goldSoft.withValues(alpha: .34))),
        child: const Center(child: Text('🧠', style: TextStyle(fontSize: 23)))),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Viril', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        Text(context.tr('app_tagline'), style: const TextStyle(color: VirilColors.muted, fontSize: 11)),
      ])),
    ]));
  }
}
