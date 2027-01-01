import 'dart:ui' as ui;
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/data/viril_store.dart';
import '../../core/models/viril_task.dart';
import '../../core/theme/viril_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/viril_coin.dart';
import 'diary_tools_card.dart';
import 'tools_screen.dart';
import '../ai/viril_ai_screen.dart';
import '../profile/data/profile_store.dart';
import '../profile/data/global_league_data.dart';
import '../profile/widgets/league_emblem.dart';
import '../profile/widgets/profile_avatar.dart';
import '../profile/viril_store_screen.dart';
import 'plan_history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onOpenProfile});
  final VoidCallback? onOpenProfile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _period = 'day';
  static const _widgetsPreferenceKey = 'viril.home.widgets.v1';
  bool _showLevel = true;
  bool _showGoals = true;
  bool _showDiary = true;
  bool _showTools = true;
  bool _businessZoneOpen = false;
  int? _closeSwipePointer;
  Offset? _closeSwipeStart;
  bool _closeSwipeHandled = false;
  String? _expandedQuickRail;
  List<String> _dailyQuotes = const [];
  Timer? _sideHandlePulseTimer;
  Timer? _sideHandleResetTimer;
  bool _sideHandlePulsing = false;

  @override
  void initState() {
    super.initState();
    _loadWidgetPreferences();
    _loadDailyQuotes();
    ProfileStore.instance.initialize();
    _sideHandlePulseTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || _expandedQuickRail == 'quests') return;
      _sideHandleResetTimer?.cancel();
      setState(() => _sideHandlePulsing = true);
      _sideHandleResetTimer = Timer(const Duration(milliseconds: 720), () {
        if (mounted) setState(() => _sideHandlePulsing = false);
      });
    });
  }

  @override
  void dispose() {
    _sideHandlePulseTimer?.cancel();
    _sideHandleResetTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDailyQuotes() async {
    try {
      final raw = await rootBundle.loadString('assets/quotes/quotes.json');
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final quotes = decoded.whereType<String>().toList();
        if (mounted && quotes.isNotEmpty) {
          setState(() => _dailyQuotes = quotes);
        }
      }
    } catch (error) {
      debugPrint('Viril daily quotes could not be loaded: $error');
    }
  }

  Future<void> _loadWidgetPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_widgetsPreferenceKey);
    if (!mounted || saved == null) return;
    setState(() {
      _showLevel = saved.contains('level');
      _showGoals = saved.contains('goals');
      _showDiary = saved.contains('diary');
      _showTools = saved.contains('tools');
    });
  }

  Future<void> _saveWidgetPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = <String>[
      if (_showLevel) 'level',
      if (_showGoals) 'goals',
      if (_showDiary) 'diary',
      if (_showTools) 'tools',
    ];
    await prefs.setStringList(_widgetsPreferenceKey, enabled);
  }

  Future<void> _showWidgetsSheet() async {
    var level = _showLevel;
    var goals = _showGoals;
    var diary = _showDiary;
    var tools = _showTools;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 340),
        reverseDuration: Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      backgroundColor: VirilColors.stone,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        side: BorderSide(color: VirilColors.line),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refresh) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 38, height: 4, decoration: BoxDecoration(
                color: VirilColors.goldSoft, borderRadius: BorderRadius.circular(4))),
              const SizedBox(height: 16),
              Row(children: [
                const Icon(Icons.dashboard_customize_rounded, color: VirilColors.gold),
                const SizedBox(width: 9),
                const Expanded(child: Text('Виджеты главной', style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w900))),
                TextButton(onPressed: () => refresh(() {
                  level = true; goals = true; diary = true; tools = true;
                }), child: const Text('Сбросить')),
              ]),
              const SizedBox(height: 5),
              const Align(alignment: Alignment.centerLeft, child: Text(
                'Выбери, какие блоки показывать на рабочем столе',
                style: TextStyle(color: VirilColors.muted, fontSize: 11))),
              const SizedBox(height: 10),
              _widgetSwitch('Уровень, лига и эпоха', 'XP и текущий уровень',
                Icons.military_tech_rounded, level, (v) => refresh(() => level = v)),
              _widgetSwitch('Мои планы', 'Планы на день, неделю, месяц и год',
                Icons.flag_rounded, goals, (v) => refresh(() => goals = v)),
              _widgetSwitch('Дневник', 'Личные записи и рефлексия',
                Icons.menu_book_rounded, diary, (v) => refresh(() => diary = v)),
              _widgetSwitch('Инструменты', 'Дополнительные инструменты Viril',
                Icons.build_circle_rounded, tools, (v) => refresh(() => tools = v)),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: FilledButton(
                onPressed: () async {
                  setState(() {
                    _showLevel = level;
                    _showGoals = goals;
                    _showDiary = diary;
                    _showTools = tools;
                  });
                  await _saveWidgetPreferences();
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
                child: const Text('Сохранить настройки'),
              )),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _widgetSwitch(String title, String subtitle, IconData icon,
      bool value, ValueChanged<bool> onChanged) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    value: value,
    onChanged: onChanged,
    secondary: Icon(icon, color: VirilColors.gold, size: 21),
    title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
    subtitle: Text(subtitle, style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
  );

  static const _periods = <String, String>{
    'day': 'День',
    'week': 'Неделя',
    'month': 'Месяц',
    'year': 'Год',
  };

  @override
  Widget build(BuildContext context) {
    final store = VirilStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 650;
          final gap = compact ? 14.0 : 16.0;
          return Listener(
            onPointerDown: (event) {
              if (_businessZoneOpen) {
                _closeSwipePointer = event.pointer;
                _closeSwipeStart = event.position;
                _closeSwipeHandled = false;
              }
            },
            onPointerMove: (event) {
              if (!_businessZoneOpen || _closeSwipePointer != event.pointer ||
                  _closeSwipeStart == null || _closeSwipeHandled) return;
              final dy = event.position.dy - _closeSwipeStart!.dy;
              final dx = (event.position.dx - _closeSwipeStart!.dx).abs();
              if (dy > 16 && dx < dy * .85) {
                _closeSwipeHandled = true;
                setState(() => _businessZoneOpen = false);
              }
            },
            onPointerUp: (event) {
              if (_closeSwipePointer == event.pointer) {
                _closeSwipePointer = null; _closeSwipeStart = null; _closeSwipeHandled = false;
              }
            },
            onPointerCancel: (event) {
              if (_closeSwipePointer == event.pointer) {
                _closeSwipePointer = null; _closeSwipeStart = null; _closeSwipeHandled = false;
              }
            },
            child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
            padding: EdgeInsets.fromLTRB(16, compact ? 3 : 7, 16, 84),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _topBar(store),
                if (_showLevel) ...[
                  SizedBox(height: gap),
                  Align(alignment: Alignment.center, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: _levelBar(store))),
                ],
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedOpacity(
                          opacity: _businessZoneOpen ? 0 : 1,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeInOutCubic,
                          child: IgnorePointer(
                            ignoring: _businessZoneOpen,
                            child: _showGoals
                            ? _fadingGoalsCard(store, compact)
                            : Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.dashboard_customize_rounded, color: VirilColors.gold.withValues(alpha: .7), size: 32),
                                const SizedBox(height: 8),
                                const Text('Рабочий стол настроен', style: TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                const Text('Добавь нужные блоки через «Виджеты»', textAlign: TextAlign.center,
                                  style: TextStyle(color: VirilColors.muted, fontSize: 11)),
                              ])),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: !_businessZoneOpen,
                          child: AnimatedOpacity(
                            opacity: _businessZoneOpen ? 1 : 0,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeInOutCubic,
                            child: AnimatedSlide(
                              offset: _businessZoneOpen ? Offset.zero : const Offset(0, .08),
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeInOutCubic,
                              child: GlassCard(
                                radius: 22,
                                padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Center(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setState(() => _businessZoneOpen = false),
                                        onVerticalDragUpdate: (details) {
                                          if (details.delta.dy < -1) {
                                            setState(() => _businessZoneOpen = false);
                                          }
                                        },
                                        child: SizedBox(
                                          width: 64,
                                          height: 23,
                                          child: Center(
                                            child: Icon(Icons.keyboard_arrow_down_rounded,
                                              color: VirilColors.ice.withValues(alpha: .9), size: 23),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    const Text('Бизнес зона',
                                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 12),
                                    Align(
                                      alignment: Alignment.topLeft,
                                      child: SizedBox(
                                        width: 142,
                                        height: 142,
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(18),
                                            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                              builder: (_) => const _BusinessExpensesScreen(),
                                            )),
                                            child: Container(
                                              padding: const EdgeInsets.all(13),
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(18),
                                                gradient: const LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [Color(0x553A3F47), Color(0x30202730), Color(0x1810151D)],
                                                ),
                                                border: Border.all(color: const Color(0x559AA5B3)),
                                              ),
                                              child: const Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Icon(Icons.account_balance_wallet_outlined,
                                                    color: VirilColors.ice, size: 27),
                                                  Text('Расходы',
                                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                                                  Text('Учёт и история',
                                                    style: TextStyle(color: VirilColors.muted, fontSize: 10)),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_expandedQuickRail == 'diary' || _expandedQuickRail == 'tools')
                        Positioned(
                          bottom: 8,
                          left: _expandedQuickRail == 'diary' ? 0 : null,
                          right: _expandedQuickRail == 'tools' ? 0 : null,
                          child: SizedBox(
                            width: 188,
                            child: _HomeQuickRail(
                              type: _expandedQuickRail!,
                              onClose: () => setState(() => _expandedQuickRail = null),
                              onSelect: (item) {
                                if (_expandedQuickRail == 'tools') {
                                  _openQuickTool(item);
                                } else {
                                  _openQuickDiary(item);
                                }
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedOpacity(
                  opacity: _businessZoneOpen ? 0 : 1,
                  duration: const Duration(milliseconds: 180),
                  child: IgnorePointer(
                    ignoring: _businessZoneOpen,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _businessZoneOpen = true),
                      onVerticalDragUpdate: (details) {
                        if (details.delta.dy < -1) setState(() => _businessZoneOpen = true);
                      },
                      child: SizedBox(
                        height: 27,
                        child: Center(
                          child: Container(
                            width: 116,
                            height: 23,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF171D26).withValues(alpha: .92),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: VirilColors.ice.withValues(alpha: .42),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: VirilColors.ice.withValues(alpha: .10),
                                  blurRadius: 9,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.keyboard_arrow_up_rounded,
                                  color: VirilColors.ice, size: 19),
                                SizedBox(width: 4),
                                Text('БИЗНЕС ЗОНА',
                                  style: TextStyle(
                                    color: VirilColors.text,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: .75,
                                  )),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedOpacity(
                  opacity: _businessZoneOpen ? 0 : 1,
                  duration: const Duration(milliseconds: 260),
                  child: IgnorePointer(
                    ignoring: _businessZoneOpen,
                    child: _showDiary || _showTools
                  ? Row(
                    children: [
                      if (_showDiary) Expanded(child: DiaryToolsCard(onTap: _openDiary, expanded: _expandedQuickRail == 'diary')),
                      if (_showDiary) const SizedBox(width: 7),
                      _virilAiButton(),
                      if (_showTools) const SizedBox(width: 7),
                      if (_showTools) Expanded(child: ToolsLauncherCard(onTap: _openTools, expanded: _expandedQuickRail == 'tools')),
                    ],
                  )
                : Center(child: _virilAiButton()),
                  ),
                ),
              ],
            ),
              ),
              if (_expandedQuickRail == 'quests')
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _expandedQuickRail = null),
                    child: const SizedBox.expand(),
                  ),
                ),
              if (_expandedQuickRail == 'quests')
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _HomeSideRail(
                      onQuest: () {
                        setState(() => _expandedQuickRail = null);
                        _showDailyQuest();
                      },
                    ),
                  ),
                ),
                      if (_expandedQuickRail != 'quests')
                        Positioned(
                          right: 0,
                          top: 0,
                          bottom: 0,
                          width: 18,
                          child: Center(
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onHorizontalDragEnd: (details) {
                                if ((details.primaryVelocity ?? 0) < -80) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _expandedQuickRail = 'quests');
                                }
                              },
                              child: SizedBox(
                                width: 18,
                                height: 104,
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 260),
                                    curve: Curves.easeInOut,
                                    width: 5,
                                    height: 70,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFD0D4DA),
                                      borderRadius: BorderRadius.circular(5),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.white.withValues(
                                            alpha: _sideHandlePulsing ? .72 : .22,
                                          ),
                                          blurRadius: _sideHandlePulsing ? 13 : 5,
                                          spreadRadius: _sideHandlePulsing ? 2 : .5,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

            ],
            ),
          );
        },
      ),
    );
  }

  Widget _topBar(VirilStore store) => AnimatedBuilder(
    animation: ProfileStore.instance,
    builder: (context, _) {
      final profile = ProfileStore.instance;
      return SizedBox(
        width: double.infinity,
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Tooltip(
                      message: 'Профиль · ${profile.name}',
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: widget.onOpenProfile ?? () => _showInfo('Профиль', 'Открой вкладку «Профиль» в нижней панели.'),
                          child: ProfileAvatar(profile: profile, size: 42, iconSize: 20),
                        ),
                      ),
                    ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(profile.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tooltip(
                  message: 'Активность и рекорды',
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () => _showActivitySheet(store),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                        decoration: BoxDecoration(color: VirilColors.stone, borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: VirilColors.line)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.local_fire_department_rounded, color: VirilColors.lava, size: 18),
                          const SizedBox(width: 4),
                          Text('${store.activeDaysStreak}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Открыть магазин V-Coin',
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const VirilStoreScreen()),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        decoration: BoxDecoration(
                          color: VirilColors.gold.withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: VirilColors.gold.withValues(alpha: .42)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const VirilCoin(size: 19, animate: false),
                          const SizedBox(width: 4),
                          Text('${store.vcoins}', style: const TextStyle(
                            color: VirilColors.gold, fontSize: 12, fontWeight: FontWeight.w900)),
                        ]),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Виджеты главной',
                  child: Material(
                    color: VirilColors.stone,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15),
                      side: const BorderSide(color: VirilColors.goldSoft)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: _showWidgetsSheet,
                      child: const SizedBox(width: 40, height: 40,
                        child: Icon(Icons.dashboard_customize_rounded, color: VirilColors.gold, size: 19)),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Уведомления',
                  child: Material(
                    color: VirilColors.stone,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15),
                      side: const BorderSide(color: VirilColors.line)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () => _showInfo('Уведомления', 'Центр уведомлений будет подключён на следующем этапе.'),
                      child: const SizedBox(width: 40, height: 40,
                        child: Icon(Icons.notifications_none_rounded, color: VirilColors.ice, size: 20)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ));
    },
  );

  Future<void> _showActivitySheet(VirilStore store) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: VirilColors.stone,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        side: BorderSide(color: VirilColors.line),
      ),
      builder: (sheetContext) => AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final history = store.recentActiveDays;
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(sheetContext).size.height * .82),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: Container(
                    width: 38, height: 4,
                    decoration: BoxDecoration(color: VirilColors.goldSoft, borderRadius: BorderRadius.circular(4)),
                  )),
                  const SizedBox(height: 16),
                  Row(children: [
                    const Expanded(child: Text('Активность', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
                    IconButton(
                      tooltip: 'Закрыть',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded, color: VirilColors.muted),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      gradient: LinearGradient(
                        colors: [VirilColors.lava.withValues(alpha: .18), VirilColors.stoneLight.withValues(alpha: .65)],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                      border: Border.all(color: VirilColors.lava.withValues(alpha: .32)),
                    ),
                    child: Row(children: [
                      const _ActivityFlame(),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('ТЕКУЩАЯ СЕРИЯ', style: TextStyle(
                          color: VirilColors.muted, fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text('${store.activeDaysStreak} дней подряд', style: const TextStyle(
                          fontSize: 21, fontWeight: FontWeight.w900, color: VirilColors.text)),
                        const SizedBox(height: 3),
                        Text('Сегодня заработано ${store.todayXp} XP', style: const TextStyle(
                          color: VirilColors.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                      ])),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _activityRecordCard('ЛУЧШАЯ СЕРИЯ', '${store.bestActiveDaysStreak}', Icons.emoji_events_rounded)),
                    const SizedBox(width: 9),
                    Expanded(child: _activityRecordCard('ДНЕЙ АКТИВНОСТИ', '${store.activeDaysCount}', Icons.calendar_month_rounded)),
                  ]),
                  const SizedBox(height: 18),
                  const Text('ИСТОРИЯ РЕКОРДОВ', style: TextStyle(
                    color: VirilColors.gold, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  if (history.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Text('Пока нет записей. Выполни первую цель, чтобы начать историю активности.',
                        textAlign: TextAlign.center, style: TextStyle(color: VirilColors.muted, fontSize: 12, height: 1.4)),
                    )
                  else
                    ...history.take(6).map((day) {
                      final date = '${day.day.toString().padLeft(2, '0')}.${day.month.toString().padLeft(2, '0')}.${day.year}';
                      final xp = store.xpForDay(day);
                      final completed = store.completedOn(day).length;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(children: [
                          Container(
                            width: 34, height: 34,
                            decoration: BoxDecoration(
                              color: VirilColors.lava.withValues(alpha: .10),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.local_fire_department_rounded, color: VirilColors.lava, size: 19),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(date, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                            Text('$completed выполнено · $xp XP', style: const TextStyle(
                              color: VirilColors.muted, fontSize: 10)),
                          ])),
                          if (day.year == DateTime.now().year && day.month == DateTime.now().month && day.day == DateTime.now().day)
                            const Text('СЕГОДНЯ', style: TextStyle(
                              color: VirilColors.gold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .8)),
                        ]),
                      );
                    }),
                ],
              ),
                ),
              ),
              ),
          );
        },
      ),
    );
  }

  Widget _activityRecordCard(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: VirilColors.stoneLight.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: VirilColors.line),
    ),
    child: Row(children: [
      Icon(icon, color: VirilColors.gold, size: 18),
      const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(
          color: VirilColors.muted, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: .5)),
      ])),
    ]),
  );

  Widget _levelBar(VirilStore store) {
    final leagueIndex = GlobalLeagueData.leagueIndexForXp(store.xp);
    final epochIndex = GlobalLeagueData.epochIndexForLeague(leagueIndex);
    final epoch = GlobalLeagueData.epochs[epochIndex];
    final leagueName = GlobalLeagueData.allLeagues[leagueIndex];
    final xpToNext = GlobalLeagueData.xpToNextLevel(store.xp);
    final progress = (store.levelProgress / 100).clamp(0.0, 1.0);

    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              LeagueEmblem(
                number: leagueIndex + 1,
                materialName: leagueName,
                size: 38,
                unlocked: true,
                active: true,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      epoch.name.split('—').first.trim().toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: VirilColors.gold,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      leagueName.toUpperCase() + ' ЛИГА',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: VirilColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Лига ' + (leagueIndex + 1).toString() + ' из 60',
                      style: const TextStyle(
                        color: VirilColors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Уровень ' + store.level.toString(),
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: VirilColors.ice,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    xpToNext == 0 ? 'Максимальный уровень' : xpToNext.toString() + ' XP до следующего',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: VirilColors.muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final filledWidth = constraints.maxWidth * progress;
                return SizedBox(
                  width: constraints.maxWidth,
                  height: 5,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Positioned.fill(
                        child: ColoredBox(color: VirilColors.line),
                      ),
                      if (filledWidth > 0)
                        Container(
                          width: filledWidth,
                          height: 5,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                Color(0xFFF7FCFF),
                                Color(0xFFBDEBFF),
                                Color(0xFF45BFFF),
                                Color(0xFF168FEA),
                              ],
                              stops: [0.0, .34, .72, 1.0],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Fade the entire plans surface, including its border and texture,
  // into the quick-action area rather than painting a dark overlay.
  Widget _fadingGoalsCard(VirilStore store, bool compact) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        final height = bounds.height;
        final fadeStart = height > 0 ? (1 - 8 / height).clamp(0.0, 1.0).toDouble() : 1.0;
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.white, Colors.white, Colors.transparent],
          stops: [0.0, fadeStart, 1.0],
        ).createShader(bounds);
      },
      child: _goalsCard(store, compact),
    );
  }

  Widget _goalsCard(VirilStore store, bool compact) {
    final goals = (_period == 'day'
      ? store.dailyTasksFor(DateTime.now())
      : store.tasks.where((task) => task.period == _period).toList())
      .where((task) => _period == 'day' || !task.completed)
      .toList()
      ..sort((a, b) {
        if (a.isPriority != b.isPriority) return a.isPriority ? -1 : 1;
        return a.createdAt.compareTo(b.createdAt);
      });
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: GlassCard(
      radius: 22,
      padding: EdgeInsets.all(compact ? 11 : 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Expanded(child: Text('Мои планы', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900))),
          Material(
            color: VirilColors.ice.withValues(alpha: .13),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PlanHistoryScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: VirilColors.ice.withValues(alpha: .35)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.history_rounded, color: VirilColors.ice, size: 16),
                  SizedBox(width: 5),
                  Text('История', style: TextStyle(
                    color: VirilColors.ice, fontSize: 10, fontWeight: FontWeight.w800,
                  )),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 5),
          _periodSelector(),
          const SizedBox(width: 5),
          Material(
            color: VirilColors.ice.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _showAddGoalDialog,
              child: const Padding(
                padding: EdgeInsets.all(7),
                child: Icon(Icons.add_rounded, color: VirilColors.ice, size: 22),
              ),
            ),
          ),
        ]),
        SizedBox(height: compact ? 8 : 11),
        SizedBox(height: compact ? 7 : 10),
        Expanded(
          child: goals.isEmpty
            ? Center(
                child: _period == 'day'
                    ? _dailyQuote()
                    : Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.flag_outlined, color: VirilColors.muted.withValues(alpha: .8), size: 29),
                        const SizedBox(height: 7),
                        const Text('Здесь появятся твои цели', style: TextStyle(
                          color: VirilColors.muted, fontSize: 12, fontWeight: FontWeight.w600,
                        )),
                        const SizedBox(height: 3),
                        const Text('Нажми + и создай первую', style: TextStyle(color: VirilColors.muted, fontSize: 10)),
                      ]),
              )
            : ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: goals.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: VirilColors.line),
                itemBuilder: (context, index) => _GoalTile(key: ValueKey(goals[index].id), task: goals[index], number: index + 1),
              ),
        ),
      ]),
        ),
      ),
    );
  }

  Widget _periodSelector() => Material(
    color: VirilColors.ice.withValues(alpha: .17),
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        final periods = _periods.keys.toList(growable: false);
        final currentIndex = periods.indexOf(_period);
        setState(() => _period = periods[(currentIndex + 1) % periods.length]);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: VirilColors.ice.withValues(alpha: .55)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_periods[_period]!, style: const TextStyle(
            fontSize: 10, fontWeight: FontWeight.w800, color: VirilColors.ice)),
          const SizedBox(width: 5),
          const Icon(Icons.autorenew_rounded, size: 16, color: VirilColors.ice),
        ]),
      ),
    ),
  );

  Widget _dailyQuote() {
    final fallback = 'Время нельзя накопить. Его можно только вложить — или потерять.';
    final dayNumber = DateTime.now().difference(DateTime(2025, 1, 1)).inDays;
    final quote = _dailyQuotes.isEmpty
        ? fallback
        : _dailyQuotes[dayNumber % _dailyQuotes.length];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.local_fire_department_rounded,
                color: VirilColors.lava.withValues(alpha: .9), size: 16),
            const SizedBox(width: 6),
            const Text('МЫСЛЬ ДНЯ', style: TextStyle(
              color: VirilColors.gold, fontSize: 9, letterSpacing: 1.8,
              fontWeight: FontWeight.w900,
            )),
          ]),
          const SizedBox(height: 13),
          Text(
            '«$quote»',
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: VirilColors.text, fontSize: 15, height: 1.45,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 11),
          Container(
            width: 28, height: 2,
            decoration: BoxDecoration(
              color: VirilColors.lava.withValues(alpha: .8),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _periodButton(String value, String label) {
    final selected = _period == value;
    return Material(
      color: selected ? VirilColors.ice.withValues(alpha: .17) : VirilColors.stoneLight.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _period = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? VirilColors.ice.withValues(alpha: .55) : VirilColors.line),
          ),
          child: Center(child: Text(label, style: TextStyle(
            fontSize: 11, fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? VirilColors.ice : VirilColors.muted,
          ))),
        ),
      ),
    );
  }


  Future<void> _showAddGoalDialog() async {
    final controller = TextEditingController();
    var reward = 5;
    var goalPeriod = _period;
    var priority = false;
    DateTime? plannedStartAt;
    DateTime? plannedEndAt;

    bool hasCalendarDate(DateTime? value) => value != null && value.year != 2000;
    int? minutesOf(DateTime? value) => value == null || (value.year != 2000 && value.hour == 0 && value.minute == 0) ? null : value.hour * 60 + value.minute;

    String dateLabel(DateTime? value) {
      if (value == null || !hasCalendarDate(value)) return 'Не задана';
      return '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';
    }

    String timeLabel(DateTime? value) {
      if (value == null || (value.year != 2000 && value.hour == 0 && value.minute == 0)) return 'Выбрать время';
      return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    }

    Future<DateTime?> pickDate(
      BuildContext pickerContext,
      DateTime? current, {
      required bool isEnd,
    }) async {
      final initial = hasCalendarDate(current)
          ? current!
          : (isEnd && hasCalendarDate(plannedStartAt)
              ? plannedStartAt!
              : DateTime.now());
      final picked = await showDatePicker(
        context: pickerContext,
        initialDate: initial,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        helpText: isEnd ? 'Дата завершения' : 'Дата начала',
        builder: (context, child) => Theme(
          data: Theme.of(context).copyWith(
            brightness: Brightness.dark,
            colorScheme: const ColorScheme.dark(
              primary: VirilColors.ice,
              surface: Color(0xFF090D13),
              onSurface: VirilColors.text,
            ),
            datePickerTheme: const DatePickerThemeData(
              backgroundColor: Color(0xFF090D13),
              headerBackgroundColor: Color(0xFF202833),
              headerForegroundColor: VirilColors.ice,
            ),
            dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF090D13)),
          ),
          child: child!,
        ),
      );
      if (picked == null) return null;
      final minutes = minutesOf(current);
      return DateTime(picked.year, picked.month, picked.day,
          minutes == null ? 0 : minutes ~/ 60,
          minutes == null ? 0 : minutes % 60);
    }

    Future<DateTime?> pickTime(
      BuildContext pickerContext,
      DateTime? current, {
      required bool isEnd,
    }) async {
      final existingMinutes = minutesOf(current);
      final initialTime = TimeOfDay(
        hour: existingMinutes == null ? (isEnd ? 10 : 9) : existingMinutes ~/ 60,
        minute: existingMinutes == null ? 0 : existingMinutes % 60,
      );
      final picked = await showTimePicker(
        context: pickerContext,
        initialTime: initialTime,
        helpText: isEnd ? 'ВРЕМЯ ЗАВЕРШЕНИЯ' : 'ВРЕМЯ НАЧАЛА',
        builder: (context, child) => Theme(
          data: Theme.of(context).copyWith(
            brightness: Brightness.dark,
            colorScheme: const ColorScheme.dark(
              primary: VirilColors.gold,
              surface: VirilColors.stone,
              onSurface: VirilColors.text,
            ),
            dialogTheme: const DialogThemeData(backgroundColor: VirilColors.stone),
          ),
          child: child!,
        ),
      );
      if (picked == null) return null;
      final date = hasCalendarDate(current) ? current! : DateTime(2000, 1, 1);
      return DateTime(date.year, date.month, date.day, picked.hour, picked.minute);
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Container(
          constraints: BoxConstraints(maxWidth: 420, maxHeight: MediaQuery.of(context).size.height - 32),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF9CA5B1), width: 0.8),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF25282E), Color(0xFF191C22), Color(0xFF0A0C10)]),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Expanded(child: Text('Новая цель', style: TextStyle(color: VirilColors.text, fontSize: 20, fontWeight: FontWeight.w800))),
            IconButton(
              tooltip: priority ? 'Снять приоритет' : 'Сделать приоритетной',
              onPressed: () => setDialogState(() => priority = !priority),
              icon: Icon(priority ? Icons.star_rounded : Icons.star_border_rounded,
                color: priority ? VirilColors.gold : VirilColors.muted, size: 28),
            ),
          ]),
          const SizedBox(height: 12),
          Flexible(child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  autofocus: false,
                  maxLength: 90,
                  decoration: const InputDecoration(hintText: 'Напиши свою цель'),
                ),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _GoalCycleSelector(label: 'ПЕРИОД', value: _periods[goalPeriod]!,
                      onTap: () => setDialogState(() {
                        const order = ['day', 'week', 'month', 'year'];
                        goalPeriod = order[(order.indexOf(goalPeriod) + 1) % order.length];
                      })),
                  ])),
                  const SizedBox(width: 8),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _GoalCycleSelector(label: 'XP', value: '$reward XP',
                      onTap: () => setDialogState(() => reward = reward == 5 ? 10 : 5)),
                  ])),
                ]),
                const SizedBox(height: 14),
                const Text('СРОКИ ДОСТИЖЕНИЯ · НЕОБЯЗАТЕЛЬНО',
                  style: TextStyle(color: VirilColors.gold, fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _GoalDeadlineButton(
                      icon: Icons.play_arrow_rounded, label: 'Дата начала',
                      value: dateLabel(plannedStartAt),
                      onTap: () async {
                        final picked = await pickDate(dialogContext, plannedStartAt, isEnd: false);
                        if (picked != null) setDialogState(() => plannedStartAt = picked);
                      },
                    ),),
                  const SizedBox(width: 8),
                  Expanded(child: _GoalDeadlineButton(
                      icon: Icons.flag_outlined, label: 'Дата завершения',
                      value: dateLabel(plannedEndAt),
                      onTap: () async {
                        final picked = await pickDate(dialogContext, plannedEndAt, isEnd: true);
                        if (picked != null) setDialogState(() => plannedEndAt = picked);
                      },
                    ),),
                ]),
                const SizedBox(height: 7),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _GoalDeadlineButton(
                      icon: Icons.schedule_rounded, label: 'Время начала',
                      value: timeLabel(plannedStartAt),
                      onTap: () async {
                        final picked = await pickTime(dialogContext, plannedStartAt, isEnd: false);
                        if (picked != null) setDialogState(() => plannedStartAt = picked);
                      },
                    ),),
                  const SizedBox(width: 8),
                  Expanded(child: _GoalDeadlineButton(
                      icon: Icons.alarm_rounded, label: 'Время завершения',
                      value: timeLabel(plannedEndAt),
                      onTap: () async {
                        final picked = await pickTime(dialogContext, plannedEndAt, isEnd: true);
                        if (picked != null) setDialogState(() => plannedEndAt = picked);
                      },
                    ),),
                ]),
                  if (plannedStartAt != null || plannedEndAt != null)
                    TextButton.icon(
                      onPressed: () => setDialogState(() {
                        plannedStartAt = null;
                        plannedEndAt = null;
                      }),
                      icon: const Icon(Icons.close_rounded, size: 15),
                      label: const Text('Очистить сроки'),
                    ),
              ],
            ),
          ),
          ),
          const SizedBox(height: 10),
          Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
            TextButton(style: TextButton.styleFrom(foregroundColor: VirilColors.ice, backgroundColor: const Color(0xFF252A32), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFF626C79)))), onPressed: () => Navigator.pop(dialogContext), child: const Text('Отмена')),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF384554),
                foregroundColor: VirilColors.text,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFF8493A5), width: .8)),
              ),
              onPressed: () async {
                if (controller.text.trim().isEmpty) return;
                final startHasDate = hasCalendarDate(plannedStartAt);
                final endHasDate = hasCalendarDate(plannedEndAt);
                if (startHasDate && endHasDate &&
                    plannedEndAt!.isBefore(DateTime(plannedStartAt!.year, plannedStartAt!.month, plannedStartAt!.day))) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Дата завершения не может быть раньше даты начала')),
                  );
                  return;
                }
                if (!startHasDate && !endHasDate && plannedStartAt != null && plannedEndAt != null &&
                    !plannedEndAt!.isAfter(plannedStartAt!)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Время завершения должно быть позже времени начала')),
                  );
                  return;
                }
                FocusScope.of(dialogContext).unfocus();
                await Future<void>.delayed(const Duration(milliseconds: 220));
                await VirilStore.instance.addTask(
                  controller.text, 'Личная цель', period: goalPeriod, xpReward: reward,
                  isPriority: priority,
                  plannedStartAt: plannedStartAt,
                  plannedEndAt: plannedEndAt,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Добавить'),
            ),
          ]),
          ]),
          ),
          ),
          ),
      ),
    );
    controller.dispose();
  }

  Widget _virilAiButton() => Tooltip(
    message: 'Открыть Viril AI',
    child: Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _openVirilAi,
        child: Container(
          width: 49,
          height: 49,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                VirilColors.chartBlue.withValues(alpha: .25),
                VirilColors.violet.withValues(alpha: .19),
              ],
            ),
            border: Border.all(color: VirilColors.chartBlue.withValues(alpha: .72), width: 1.2),
            boxShadow: [
              BoxShadow(color: VirilColors.chartBlue.withValues(alpha: .18), blurRadius: 17, spreadRadius: 1),
            ],
          ),
          child: const Center(
            child: Text('AI', style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: .2,
              shadows: [
                Shadow(color: VirilColors.chartBlue, blurRadius: 10),
              ],
            )),
          ),
        ),
      ),
    ),
  );

  void _openVirilAi() {
    Navigator.of(context).push(PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 430),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => const VirilAiScreen(),
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, .035),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ));
  }

  void _openDiary() {
    setState(() => _expandedQuickRail =
        _expandedQuickRail == 'diary' ? null : 'diary');
  }

  void _openTools() {
    setState(() => _expandedQuickRail =
        _expandedQuickRail == 'tools' ? null : 'tools');
  }

  Future<void> _showDailyQuest() async {
    const quests = <(String, String, String)>[
      ('Начни разговор первым', 'Поздоровайся и начни короткий дружелюбный разговор со знакомым человеком.', 'ОБЩЕНИЕ'),
      ('Скажи спасибо', 'Поблагодари человека за конкретную помощь или доброе дело.', 'ВНИМАНИЕ'),
      ('Задай хороший вопрос', 'Задай знакомому человеку один вопрос и внимательно выслушай ответ.', 'УВЕРЕННОСТЬ'),
      ('Наведи порядок', 'Выдели 10 минут и приведи в порядок своё рабочее место.', 'ДИСЦИПЛИНА'),
      ('Узнай новое', 'Прочитай небольшую статью или изучи одну новую тему в течение 10 минут.', 'ИНТЕЛЛЕКТ'),
      ('Запиши мысль', 'Открой дневник Viril и запиши одну мысль о сегодняшнем дне.', 'РЕФЛЕКСИЯ'),
      ('Сделай доброе дело', 'Помоги близкому или знакомому человеку в небольшом повседневном деле.', 'ДОБРОТА'),
    ];
    final now = DateTime.now();
    final dayNumber = DateTime(now.year, now.month, now.day)
        .difference(DateTime(2025, 1, 1)).inDays;
    final quest = quests[dayNumber.abs() % quests.length];
    final dateKey = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final prefs = await SharedPreferences.getInstance();
    final doneKey = 'viril.daily_quest.done.$dateKey';
    var completed = prefs.getBool(doneKey) ?? false;
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => Dialog(
          backgroundColor: VirilColors.stone,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: VirilColors.gold.withValues(alpha: .24)),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(21, 22, 21, 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF25282E), Color(0xFF191C22), Color(0xFF0A0C10)],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Container(
                    width: 43, height: 43,
                    decoration: BoxDecoration(
                      color: VirilColors.gold.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: VirilColors.gold.withValues(alpha: .32)),
                    ),
                    child: const Icon(Icons.help_outline_rounded, color: VirilColors.gold, size: 25),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('КВЕСТ ДНЯ', style: TextStyle(
                        color: VirilColors.gold, fontSize: 10,
                        letterSpacing: 1.5, fontWeight: FontWeight.w900)),
                      SizedBox(height: 3),
                      Text('Маленький шаг вперёд', style: TextStyle(
                        color: VirilColors.text, fontSize: 15, fontWeight: FontWeight.w900)),
                    ],
                  )),
                  IconButton(
                    tooltip: 'Закрыть',
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close_rounded, color: VirilColors.muted),
                  ),
                ]),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: VirilColors.stoneLight.withValues(alpha: .48),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: VirilColors.line),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(quest.$3, style: const TextStyle(
                      color: VirilColors.ice, fontSize: 9,
                      letterSpacing: 1.4, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    Text(quest.$1, style: const TextStyle(
                      fontSize: 21, height: 1.2, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 9),
                    Text(quest.$2, style: const TextStyle(
                      color: VirilColors.muted, fontSize: 14, height: 1.6)),
                  ]),
                ),
                const SizedBox(height: 16),
                if (completed)
                  const Row(children: [
                    Icon(Icons.check_circle_rounded, color: Color(0xFF43C58A), size: 19),
                    SizedBox(width: 8),
                    Expanded(child: Text('Квест дня выполнен. Отличная работа!',
                      style: TextStyle(color: Color(0xFF75D9A7), fontSize: 12, fontWeight: FontWeight.w800))),
                  ])
                else
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: () async {
                        await prefs.setBool(doneKey, true);
                        if (!dialogContext.mounted) return;
                        refresh(() => completed = true);
                      },
                      icon: const Icon(Icons.check_rounded, size: 19),
                      label: const Text('Отметить выполненным'),
                      style: FilledButton.styleFrom(
                        backgroundColor: VirilColors.ice.withValues(alpha: .18),
                        foregroundColor: VirilColors.ice,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openQuickTool(String item) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: VirilColors.stone,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: VirilColors.line)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 420,
            maxHeight: MediaQuery.of(dialogContext).size.height * .72),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: item == 'stopwatch'
                ? const _CompactStopwatch()
                : const PomodoroTool(),
          ),
        ),
      ),
    );
  }

  void _openQuickDiary(String item) {
    final page = switch (item) {
      'journal' => const DiaryToolsPage.thoughts(),
      'words' => const DiaryToolsPage.words(),
      _ => const DiaryToolsPage.gratitude(),
    };
    setState(() => _expandedQuickRail = null);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _showInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VirilColors.stone,
        title: Text(title),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Понятно'))],
      ),
    );
  }
}


class _HomeSideRail extends StatelessWidget {
  const _HomeSideRail({required this.onQuest});

  final VoidCallback onQuest;

  @override
  Widget build(BuildContext context) => Container(
    width: 66,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
    decoration: BoxDecoration(
      borderRadius: const BorderRadius.horizontal(left: Radius.circular(19)),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF25282E), Color(0xFF191C22), Color(0xFF0A0C10)],
      ),
      border: Border.all(color: const Color(0xFF41464E).withValues(alpha: .9)),
      boxShadow: const [
        BoxShadow(color: Color(0x99000000), blurRadius: 18, offset: Offset(0, 7)),
      ],
    ),
    child: _SideRailButton(
      icon: Icons.help_outline_rounded,
      tooltip: 'Квест дня',
      onTap: onQuest,
    ),
  );
}

class _SideRailButton extends StatelessWidget {
  const _SideRailButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: const Color(0xFF30343B),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF777F89).withValues(alpha: .75)),
          ),
          child: const Icon(
            Icons.help_outline_rounded,
            color: Color(0xFFD0D4DA),
            size: 25,
          ),
        ),
      ),
    ),
  );
}

class _HomeQuickRail extends StatelessWidget {
  const _HomeQuickRail({required this.type, required this.onSelect, required this.onClose});
  final String type;
  final ValueChanged<String> onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isTools = type == 'tools';
    final entries = isTools
        ? const [('stopwatch', 'Секундомер', Icons.timer_outlined), ('pomodoro', 'Помодоро', Icons.hourglass_bottom_rounded)]
        : const [('journal', 'Дневник', Icons.menu_book_rounded), ('words', 'Новые слова', Icons.translate_rounded), ('gratitude', 'Благодарность', Icons.favorite_border_rounded)];
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF25282E), Color(0xFF191C22), Color(0xFF0A0C10)],
        ),
        border: Border.all(color: Color(0xFF41464E).withValues(alpha: .9), width: 1),
        boxShadow: const [
          BoxShadow(color: Color(0x99000000), blurRadius: 18, offset: Offset(0, 7)),
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Icon(Icons.keyboard_arrow_up_rounded, color: VirilColors.muted, size: 19),
          const SizedBox(width: 3),
          Expanded(child: Text(isTools ? 'ИНСТРУМЕНТЫ' : 'ДНЕВНИК',
            style: const TextStyle(color: VirilColors.muted, fontSize: 9,
              letterSpacing: 1.0, fontWeight: FontWeight.w900))),
          InkWell(onTap: onClose, borderRadius: BorderRadius.circular(20),
            child: const Padding(padding: EdgeInsets.all(2),
              child: Icon(Icons.keyboard_arrow_down_rounded, color: VirilColors.muted, size: 18))),
        ]),
        const SizedBox(height: 3),
        ...entries.reversed.map((entry) => Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Material(
            color: Color(0xFF292D33),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onSelect(entry.$1),
              child: SizedBox(height: 34, child: Row(children: [
                const SizedBox(width: 9),
                Icon(entry.$3, color: VirilColors.muted, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(entry.$2, style: const TextStyle(
                  color: VirilColors.text, fontSize: 10, fontWeight: FontWeight.w700))),
                const Icon(Icons.arrow_forward_ios_rounded, color: VirilColors.muted, size: 9),
                const SizedBox(width: 8),
              ])),
            ),
          ),
        )),
      ]),
    );
  }
}

class _CompactStopwatch extends StatefulWidget {
  const _CompactStopwatch();
  @override
  State<_CompactStopwatch> createState() => _CompactStopwatchState();
}

class _CompactStopwatchState extends State<_CompactStopwatch> {
  Timer? _refreshTimer;
  Timer? _countdownTimer;
  final Stopwatch _watch = Stopwatch();
  final _minutesController = TextEditingController(text: '5');
  final _secondsController = TextEditingController(text: '00');
  int _timerRemaining = 0;
  bool _countdownRunning = false;

  String get _display {
    final ms = _watch.elapsedMilliseconds;
    final minutes = (ms ~/ 60000).toString().padLeft(2, '0');
    final seconds = ((ms ~/ 1000) % 60).toString().padLeft(2, '0');
    final centiseconds = ((ms % 1000) ~/ 10).toString().padLeft(2, '0');
    return '$minutes:$seconds.$centiseconds';
  }

  String get _timerDisplay {
    final minutes = (_timerRemaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (_timerRemaining % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _toggle() {
    if (_watch.isRunning) {
      _watch.stop();
      _refreshTimer?.cancel();
    } else {
      _watch.start();
      _refreshTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
        if (mounted) setState(() {});
      });
    }
    setState(() {});
  }

  void _reset() {
    _watch.reset();
    _refreshTimer?.cancel();
    setState(() {});
  }

  void _startCountdown() {
    if (_countdownRunning) {
      _countdownTimer?.cancel();
      setState(() => _countdownRunning = false);
      return;
    }
    if (_timerRemaining <= 0) {
      final minutes = int.tryParse(_minutesController.text) ?? 0;
      final seconds = int.tryParse(_secondsController.text) ?? 0;
      _timerRemaining = (minutes.clamp(0, 999).toInt() * 60) + seconds.clamp(0, 59).toInt();
    }
    if (_timerRemaining <= 0) return;
    setState(() => _countdownRunning = true);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_timerRemaining <= 1) {
        _countdownTimer?.cancel();
        setState(() {
          _timerRemaining = 0;
          _countdownRunning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Таймер завершён')),
        );
      } else {
        setState(() => _timerRemaining--);
      }
    });
  }

  void _resetCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _countdownRunning = false;
      _timerRemaining = 0;
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _countdownTimer?.cancel();
    _minutesController.dispose();
    _secondsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    const Row(children: [Icon(Icons.timer_outlined, color: VirilColors.muted), SizedBox(width: 8),
      Text('Секундомер', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900))]),
    const SizedBox(height: 14),
    Text(_display, style: const TextStyle(fontSize: 37, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
    const SizedBox(height: 13),
    Row(children: [
      Expanded(child: OutlinedButton.icon(onPressed: _reset,
        icon: const Icon(Icons.restart_alt_rounded, size: 16), label: const Text('Сброс'))),
      const SizedBox(width: 8),
      Expanded(child: FilledButton.icon(onPressed: _toggle,
        icon: Icon(_watch.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 17),
        label: Text(_watch.isRunning ? 'Пауза' : 'Старт'))),
    ]),
    const SizedBox(height: 16),
    const Divider(color: VirilColors.line, height: 1),
    const SizedBox(height: 13),
    const Row(children: [Icon(Icons.hourglass_bottom_rounded, color: VirilColors.muted, size: 19),
      SizedBox(width: 8), Text('Таймер', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900))]),
    const SizedBox(height: 9),
    Row(children: [
      Expanded(child: TextField(controller: _minutesController, enabled: !_countdownRunning,
        keyboardType: TextInputType.number, textAlign: TextAlign.center,
        decoration: const InputDecoration(labelText: 'Минуты', isDense: true, suffixText: 'мин'))),
      const SizedBox(width: 9),
      Expanded(child: TextField(controller: _secondsController, enabled: !_countdownRunning,
        keyboardType: TextInputType.number, textAlign: TextAlign.center,
        decoration: const InputDecoration(labelText: 'Секунды', isDense: true, suffixText: 'сек'))),
    ]),
    const SizedBox(height: 10),
    Text(_timerDisplay, style: const TextStyle(fontSize: 31, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
    const SizedBox(height: 10),
    Row(children: [
      Expanded(child: OutlinedButton.icon(onPressed: _resetCountdown,
        icon: const Icon(Icons.restart_alt_rounded, size: 16), label: const Text('Сброс'))),
      const SizedBox(width: 8),
      Expanded(child: FilledButton.icon(onPressed: _startCountdown,
        icon: Icon(_countdownRunning ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 17),
        label: Text(_countdownRunning ? 'Пауза' : 'Запустить'))),
    ]),
  ]);
}

String _formatTaskDate(DateTime value) {
  final time = '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  if (value.year == 2000) return 'Время $time';
  final date = '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';
  return value.hour == 0 && value.minute == 0 ? date : '$date $time';
}

class _ActivityFlame extends StatefulWidget {
  const _ActivityFlame();

  @override
  State<_ActivityFlame> createState() => _ActivityFlameState();
}

class _ActivityFlameState extends State<_ActivityFlame> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final scale = .92 + (_controller.value * .13);
      return Transform.scale(
        scale: scale,
        child: Container(
          width: 58, height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: VirilColors.lava.withValues(alpha: .10 + _controller.value * .08),
            boxShadow: [BoxShadow(
              color: VirilColors.lava.withValues(alpha: .18 + _controller.value * .20),
              blurRadius: 12 + _controller.value * 9,
              spreadRadius: 1 + _controller.value * 2,
            )],
          ),
          child: const Icon(Icons.local_fire_department_rounded, color: VirilColors.lava, size: 39),
        ),
      );
    },
  );
}

class _GoalTile extends StatefulWidget {
  const _GoalTile({super.key, required this.task, required this.number});
  final VirilTask task;
  final int number;

  @override
  State<_GoalTile> createState() => _GoalTileState();
}

class _GoalTileState extends State<_GoalTile> {
  bool _completing = false;

  Future<void> _completeTask() async {
    if (_completing || widget.task.completed) return;
    setState(() => _completing = true);
    await Future<void>.delayed(const Duration(milliseconds: 520));
    _showCompletionNotice();
    await VirilStore.instance.toggleTask(widget.task.id);
  }

  OverlayEntry? _completionEntry;
  Timer? _completionTimer;

  void _showCompletionNotice() {
    _completionTimer?.cancel();
    _completionEntry?.remove();
    final overlay = Overlay.of(context, rootOverlay: true);
    _completionEntry = OverlayEntry(
      builder: (overlayContext) => Positioned(
        top: MediaQuery.paddingOf(overlayContext).top + 10,
        left: 14,
        right: 14,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutBack,
          builder: (context, value, child) => Opacity(
            opacity: value.clamp(0.0, 1.0).toDouble(),
            child: Transform.translate(
              offset: Offset(0, -14 * (1 - value)),
              child: Transform.scale(scale: .96 + .04 * value, child: child),
            ),
          ),
          child: GestureDetector(
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) < -150) _removeCompletionNotice();
            },
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF18382F), Color(0xFF17212D), Color(0xFF0B111A)],
                ),
                border: Border.all(color: const Color(0xFF43C58A).withValues(alpha: .65)),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF43C58A).withValues(alpha: .18),
                    blurRadius: 22, spreadRadius: 1),
                  const BoxShadow(color: Color(0x99000000), blurRadius: 22,
                    offset: Offset(0, 9)),
                ],
              ),
              child: Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF43C58A).withValues(alpha: .14),
                    border: Border.all(color: const Color(0xFF43C58A).withValues(alpha: .5)),
                  ),
                  child: const Icon(Icons.check_rounded,
                    color: Color(0xFF43C58A), size: 24),
                ),
                const SizedBox(width: 11),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('ПЛАН ВЫПОЛНЕН',
                      style: TextStyle(color: Color(0xFF75D9A7), fontSize: 10,
                        fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                    const SizedBox(height: 4),
                    Text(widget.task.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: VirilColors.text,
                        fontSize: 12, fontWeight: FontWeight.w800)),
                  ],
                )),
                const SizedBox(width: 8),
                Text('+${widget.task.xpReward} XP',
                  style: const TextStyle(color: Color(0xFF75D9A7),
                    fontSize: 12, fontWeight: FontWeight.w900)),
              ]),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_completionEntry!);
    _completionTimer = Timer(const Duration(milliseconds: 3000), _removeCompletionNotice);
  }

  void _removeCompletionNotice() {
    _completionTimer?.cancel();
    _completionTimer = null;
    _completionEntry?.remove();
    _completionEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final store = VirilStore.instance;
    final completedVisual = task.completed || _completing;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(2, 3, 0, 3),
      decoration: BoxDecoration(
        color: task.isPriority ? VirilColors.gold.withValues(alpha: .12) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: task.isPriority ? Border.all(color: VirilColors.gold.withValues(alpha: .55)) : null,
      ),
      child: Row(children: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Text('${widget.number}', style: const TextStyle(
            color: VirilColors.gold, fontSize: 12, fontWeight: FontWeight.w900)),
        ),
        Semantics(
          button: true,
          label: completedVisual ? 'План выполнен' : 'Отметить план выполненным',
          child: InkWell(
            borderRadius: BorderRadius.circular(7),
            onTap: _completeTask,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              width: 22, height: 22,
              margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
              decoration: BoxDecoration(
                color: completedVisual ? const Color(0xFF43C58A) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: completedVisual ? const Color(0xFF43C58A) : VirilColors.muted,
                  width: 1.5,
                ),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: completedVisual
                    ? const Icon(Icons.check_rounded, key: ValueKey('done'),
                        color: Colors.white, size: 17)
                    : const SizedBox(key: ValueKey('empty')),
              ),
            ),
          ),
        ),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              style: TextStyle(
                fontSize: 15, height: 1.25, fontWeight: FontWeight.w700,
                decoration: completedVisual ? TextDecoration.lineThrough : TextDecoration.none,
                color: completedVisual ? VirilColors.muted : VirilColors.text,
              ),
              child: Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
            if (task.plannedStartAt != null || task.plannedEndAt != null) ...[
              const SizedBox(height: 3),
              Text([
                if (task.plannedStartAt != null) 'Старт ${_formatTaskDate(task.plannedStartAt!)}',
                if (task.plannedEndAt != null) 'До ${_formatTaskDate(task.plannedEndAt!)}',
              ].join('  ·  '), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: VirilColors.gold, fontWeight: FontWeight.w600)),
            ],
          ],
        )),
        const SizedBox(width: 4),
        IconButton(
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 30, height: 40),
          padding: EdgeInsets.zero,
          tooltip: task.isPriority ? 'Снять приоритет' : 'Сделать главной целью',
          onPressed: () => store.setPriorityTask(task.id),
          icon: Icon(task.isPriority ? Icons.star_rounded : Icons.star_border_rounded, size: 16,
            color: task.isPriority ? VirilColors.gold : VirilColors.muted),
        ),
        Text('${task.xpReward} XP', style: const TextStyle(
          color: Color(0xFF58BFFF), fontSize: 10, fontWeight: FontWeight.w800,
        )),
        const SizedBox(width: 5),
        IconButton(
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 26, height: 40),
          padding: EdgeInsets.zero,
          tooltip: 'Удалить цель',
          onPressed: () => store.removeTask(task.id),
          icon: const Icon(Icons.close_rounded, size: 15, color: VirilColors.muted),
        ),
      ]),
    );
  }
}


class _BusinessExpensesScreen extends StatefulWidget {
  const _BusinessExpensesScreen();
  @override
  State<_BusinessExpensesScreen> createState() => _BusinessExpensesScreenState();
}

class _BusinessExpensesScreenState extends State<_BusinessExpensesScreen> {
  static const _storageKey = 'viril.business.expenses.v1';
  List<Map<String, dynamic>> _expenses = [];
  bool _loading = true;
  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) _expenses = decoded.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_expenses));
  }

  double get _total => _expenses.fold<double>(0, (sum, item) => sum + ((item['amount'] as num?)?.toDouble() ?? 0));

  Future<void> _addExpense() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    final formKey = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VirilColors.stone,
        title: const Text('Новый расход'),
        content: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(controller: title, autofocus: true, decoration: const InputDecoration(labelText: 'На что потрачено'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Укажи название' : null),
          const SizedBox(height: 10),
          TextFormField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Сумма')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Отмена')),
          FilledButton(onPressed: () async {
            final value = double.tryParse(amount.text.trim().replaceAll(',', '.'));
            if (!formKey.currentState!.validate() || value == null || value <= 0) return;
            setState(() => _expenses.insert(0, {'title': title.text.trim(), 'amount': value, 'date': DateTime.now().toIso8601String()}));
            await _save();
            if (dialogContext.mounted) Navigator.pop(dialogContext);
          }, child: const Text('Добавить')),
        ],
      ),
    );
    title.dispose();
    amount.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VirilColors.voidBlack,
    appBar: AppBar(title: const Text('Расходы'), backgroundColor: Colors.transparent),
    floatingActionButton: FloatingActionButton(onPressed: _addExpense, backgroundColor: VirilColors.ice,
      foregroundColor: VirilColors.voidBlack, child: const Icon(Icons.add_rounded)),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        GlassCard(radius: 20, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('ВСЕГО РАСХОДОВ', style: TextStyle(color: VirilColors.muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
          const SizedBox(height: 8),
          Text(_total.toStringAsFixed(2), style: const TextStyle(fontSize: 29, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('Записей: ${_expenses.length}', style: const TextStyle(color: VirilColors.muted, fontSize: 11)),
        ])),
        const SizedBox(height: 16),
        const Text('История', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        if (_expenses.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Пока нет записанных расходов', style: TextStyle(color: VirilColors.muted))))
        else
          ..._expenses.asMap().entries.map((entry) {
            final item = entry.value;
            final date = DateTime.tryParse(item['date']?.toString() ?? '');
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const CircleAvatar(backgroundColor: Color(0x223A9BCB), child: Icon(Icons.receipt_long_rounded, color: VirilColors.ice)),
              title: Text(item['title']?.toString() ?? 'Расход', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(date == null ? '' : '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}', style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text((item['amount'] as num? ?? 0).toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.w800)),
                IconButton(icon: const Icon(Icons.close_rounded, size: 17, color: VirilColors.muted), onPressed: () async {
                  setState(() => _expenses.removeAt(entry.key));
                  await _save();
                }),
              ]),
            );
          }),
      ],
    ),
  );
}


class _GoalCycleSelector extends StatelessWidget {
  const _GoalCycleSelector({required this.label, required this.value, required this.onTap});
  final String label, value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent, borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12), onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF252C35), Color(0xFF111720), Color(0xFF090D13)]),
          border: Border.all(color: const Color(0xFF3B4653)),
        ),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: VirilColors.muted,
            fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .3))),
          Text(value, style: const TextStyle(color: VirilColors.ice, fontSize: 11, fontWeight: FontWeight.w900)),
          const SizedBox(width: 3),
          const Icon(Icons.autorenew_rounded, color: VirilColors.muted, size: 14),
        ]),
      ),
    ),
  );
}

class _GoalDeadlineButton extends StatelessWidget {
  const _GoalDeadlineButton({required this.icon, required this.label, required this.value, required this.onTap});
  final IconData icon;
  final String label, value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent, borderRadius: BorderRadius.circular(12),
    child: InkWell(borderRadius: BorderRadius.circular(12), onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF252C35), Color(0xFF111720), Color(0xFF090D13)]),
          border: Border.all(color: const Color(0xFF3B4653))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: VirilColors.ice, size: 15),
            const SizedBox(width: 4),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
        ]),
      ),
    ),
  );
}

class _BusinessZoneHandlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .88)
      ..style = PaintingStyle.fill;
    final mid = size.height * .58;
    final path = Path()
      ..moveTo(0, mid)
      ..lineTo(size.width * .42, mid)
      ..lineTo(size.width * .5, size.height * .22)
      ..lineTo(size.width * .58, mid)
      ..lineTo(size.width, mid)
      ..lineTo(size.width, mid + 1.5)
      ..lineTo(size.width * .57, mid + 1.5)
      ..lineTo(size.width * .5, size.height * .22 + 1.5)
      ..lineTo(size.width * .43, mid + 1.5)
      ..lineTo(0, mid + 1.5)
      ..close();
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(covariant _BusinessZoneHandlePainter oldDelegate) => false;
}