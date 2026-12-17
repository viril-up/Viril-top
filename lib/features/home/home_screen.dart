import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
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

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  String _period = 'day';
  static const _widgetsPreferenceKey = 'viril.home.widgets.v1';
  bool _showLevel = true;
  bool _showGoals = true;
  bool _showDiary = true;
  bool _showTools = true;
  late final AnimationController _businessZoneController;
  int? _trackedPointer;
  Offset? _pointerStart;
  double _dragStartProgress = 0;
  bool _closingDragActive = false;
  double _closingDragDistance = 0;
  String? _expandedQuickRail;
  List<String> _dailyQuotes = const [];
  Timer? _sideHandlePulseTimer;
  Timer? _sideHandleResetTimer;
  bool _sideHandlePulsing = false;

  @override
  void initState() {
    super.initState();
    _businessZoneController = AnimationController(vsync: this, duration: const Duration(milliseconds: 360), reverseDuration: const Duration(milliseconds: 300))..addListener(_refreshBusinessZone);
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

  void _refreshBusinessZone() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _sideHandlePulseTimer?.cancel();
    _sideHandleResetTimer?.cancel();
    _businessZoneController.dispose();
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
          final gap = compact ? 7.0 : 10.0;
          return Listener(
            onPointerDown: (event) {
              _trackedPointer = event.pointer;
              _pointerStart = event.position;
              _dragStartProgress = _businessZoneController.value;
              _closingDragDistance = 0;
              _closingDragActive = _businessZoneController.value > .02;
            },
            onPointerMove: (event) {
              if (_trackedPointer != event.pointer || _pointerStart == null || !_closingDragActive) return;
              final dy = event.position.dy - _pointerStart!.dy;
              final dx = (event.position.dx - _pointerStart!.dx).abs();
              if (dy <= 0 || dx > dy * .9) return;
              _closingDragDistance = dy;
              final height = constraints.maxHeight.clamp(1.0, double.infinity);
              _businessZoneController.value = (_dragStartProgress - dy / (height * .72)).clamp(0.0, 1.0).toDouble();
            },
            onPointerUp: (event) {
              if (_trackedPointer == event.pointer) {
                if (_closingDragActive) {
                  if (_closingDragDistance > 34 || _businessZoneController.value < .52) {
                    _businessZoneController.animateBack(0, duration: const Duration(milliseconds: 230), curve: Curves.easeOutCubic);
                  } else {
                    _businessZoneController.animateTo(1, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
                  }
                }
                _trackedPointer = null; _pointerStart = null; _closingDragActive = false; _closingDragDistance = 0;
              }
            },
            onPointerCancel: (event) {
              if (_trackedPointer == event.pointer) {
                if (_closingDragActive) _businessZoneController.animateTo(1, duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic);
                _trackedPointer = null; _pointerStart = null; _closingDragActive = false; _closingDragDistance = 0;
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
                          opacity: 1 - _businessZoneController.value,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                          child: IgnorePointer(
                            ignoring: _businessZoneController.value > .08,
                            child: _showGoals
                            ? _goalsCard(store, compact)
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
                          ignoring: _businessZoneController.value < .02,
                          child: AnimatedBuilder(
                            animation: _businessZoneController,
                            builder: (context, _) {
                              final progress = Curves.easeOutCubic.transform(_businessZoneController.value);
                              if (progress <= .01) return const SizedBox.expand();
                              final sigma = 7.0 * progress;
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: BackdropFilter(
                                  filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                                  child: Container(
                                    color: Colors.black.withValues(alpha: .08 * progress),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: _businessZoneController.value < .92,
                          child: AnimatedBuilder(
                            animation: _businessZoneController,
                            builder: (context, child) {
                              final progress = Curves.easeOutCubic.transform(_businessZoneController.value);
                              return Opacity(
                                opacity: progress,
                                child: Transform.translate(
                                  offset: Offset(0, (1 - progress) * 42),
                                  child: child,
                                ),
                              );
                            },
                            child: GlassCard(
                                radius: 22,
                                padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Center(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => _businessZoneController.animateBack(0, duration: const Duration(milliseconds: 230), curve: Curves.easeOutCubic),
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
                SizedBox(height: gap),
                AnimatedBuilder(
                  animation: _businessZoneController,
                  builder: (context, _) => IgnorePointer(
                    ignoring: _businessZoneController.value > .02,
                    child: Opacity(
                      opacity: 1 - _businessZoneController.value,
                      child: Center(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _businessZoneController.animateTo(1, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic),
                          onVerticalDragStart: (_) { _dragStartProgress = _businessZoneController.value; },
                          onVerticalDragUpdate: (details) {
                            _businessZoneController.value = (_businessZoneController.value - details.delta.dy / 240).clamp(0.0, 1.0).toDouble();
                          },
                          onVerticalDragEnd: (details) {
                            if (_businessZoneController.value > .52 || (details.primaryVelocity ?? 0) < -90) {
                              _businessZoneController.animateTo(1, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
                            } else {
                              _businessZoneController.animateBack(0, duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: SizedBox(
                              width: 68,
                              height: 12,
                              child: CustomPaint(painter: _BusinessHandlePainter()),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedOpacity(
                  opacity: 1 - _businessZoneController.value,
                  duration: const Duration(milliseconds: 260),
                  child: IgnorePointer(
                    ignoring: _businessZoneController.value > .08,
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
              Text(
                'Уровень ' + store.level.toString(),
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: VirilColors.ice,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: VirilColors.line,
              valueColor: const AlwaysStoppedAnimation(VirilColors.ice),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Text(
                store.xp.toString() + ' XP',
                style: const TextStyle(
                  color: VirilColors.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                xpToNext == 0
                    ? 'Максимальный уровень'
                    : xpToNext.toString() + ' XP до следующего',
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
    return GlassCard(
      radius: 22,
      padding: EdgeInsets.all(compact ? 11 : 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Expanded(child: Text('Мои планы', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900))),
          Text('${goals.length} активные',
            style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
          const SizedBox(width: 4),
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
          const SizedBox(width: 10),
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
        Row(children: [
          for (final entry in _periods.entries)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _periodButton(entry.key, entry.value),
              ),
            ),
        ]),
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
                itemBuilder: (context, index) => _GoalTile(task: goals[index], number: index + 1),
              ),
        ),
      ]),
    );
  }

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
    const periodKeys = ['day', 'week', 'month', 'year'];
    const periodLabels = ['День', 'Неделя', 'Месяц', 'Год'];

    bool hasCalendarDate(DateTime? value) => value != null && value.year != 2000;
    int? minutesOf(DateTime? value) => value == null ||
        (value.year != 2000 && value.hour == 0 && value.minute == 0)
        ? null : value.hour * 60 + value.minute;

    String dateLabel(DateTime? value) {
      if (!hasCalendarDate(value)) return 'Не задана';
      final day = value!.day.toString().padLeft(2, '0');
      final month = value.month.toString().padLeft(2, '0');
      return day + '.' + month + '.' + value.year.toString();
    }

    String timeLabel(DateTime? value) {
      final minutes = minutesOf(value);
      if (minutes == null) return 'Не задано';
      return (minutes ~/ 60).toString().padLeft(2, '0') + ':' +
          (minutes % 60).toString().padLeft(2, '0');
    }

    Future<DateTime?> pickDate(BuildContext pickerContext, DateTime? current,
        {required bool isEnd}) async {
      final initial = hasCalendarDate(current)
          ? current!
          : (isEnd && hasCalendarDate(plannedStartAt) ? plannedStartAt! : DateTime.now());
      final picked = await showDatePicker(
        context: pickerContext,
        initialDate: initial,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        helpText: isEnd ? 'Дата завершения' : 'Дата начала',
      );
      if (picked == null) return null;
      final minutes = minutesOf(current);
      return DateTime(picked.year, picked.month, picked.day,
          minutes == null ? 0 : minutes ~/ 60,
          minutes == null ? 0 : minutes % 60);
    }

    Future<DateTime?> pickTime(BuildContext pickerContext, DateTime? current,
        {required bool isEnd}) async {
      final existingMinutes = minutesOf(current);
      final picked = await showTimePicker(
        context: pickerContext,
        initialTime: TimeOfDay(
          hour: existingMinutes == null ? (isEnd ? 10 : 9) : existingMinutes ~/ 60,
          minute: existingMinutes == null ? 0 : existingMinutes % 60,
        ),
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

    Widget dateTimeButton({required String title, required String value,
        required IconData icon, required VoidCallback onPressed}) => Expanded(
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: VirilColors.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 13, color: VirilColors.ice),
            const SizedBox(width: 4),
            Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9, color: VirilColors.muted))),
          ]),
          const SizedBox(height: 3),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
        ]),
      ),
    );

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final media = MediaQuery.of(dialogContext);
          const topOffset = 72.0;
          final bottomInset = media.viewInsets.bottom;
          final availableHeight = (media.size.height - topOffset - bottomInset - 12).clamp(220.0, media.size.height);
          return AnimatedPadding(
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(top: topOffset, bottom: bottomInset + 12, left: 16, right: 16),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: availableHeight),
                child: Material(
                  color: VirilColors.stone,
                  borderRadius: BorderRadius.circular(24),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(18, 16, 18, 8),
                        child: Align(alignment: Alignment.centerLeft,
                          child: Text('Новая цель', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                          child: Column(mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 90,
                decoration: const InputDecoration(
                  hintText: 'Напиши свою цель',
                  counterText: '',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(flex: 5, child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: VirilColors.stoneLight.withValues(alpha: .45),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: VirilColors.line),
                  ),
                  child: Row(children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 25, height: 34),
                      onPressed: () => setDialogState(() {
                        final index = periodKeys.indexOf(goalPeriod);
                        goalPeriod = periodKeys[(index - 1 + periodKeys.length) % periodKeys.length];
                      }),
                      icon: const Icon(Icons.chevron_left_rounded, size: 19),
                    ),
                    Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Text('ПЕРИОД', style: TextStyle(fontSize: 8, color: VirilColors.muted, letterSpacing: .7)),
                      Text(periodLabels[periodKeys.indexOf(goalPeriod)],
                        maxLines: 1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    ])),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 25, height: 34),
                      onPressed: () => setDialogState(() {
                        final index = periodKeys.indexOf(goalPeriod);
                        goalPeriod = periodKeys[(index + 1) % periodKeys.length];
                      }),
                      icon: const Icon(Icons.chevron_right_rounded, size: 19),
                    ),
                  ]),
                )),
                const SizedBox(width: 6),
                Expanded(flex: 4, child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: VirilColors.stoneLight.withValues(alpha: .45),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: VirilColors.line),
                  ),
                  child: Row(children: [
                    Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Text('НАГРАДА', style: TextStyle(fontSize: 8, color: VirilColors.muted, letterSpacing: .5)),
                      Text(reward.toString() + ' XP',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: VirilColors.ice)),
                    ])),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 28, height: 34),
                      onPressed: () => setDialogState(() => reward = reward == 5 ? 10 : 5),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      tooltip: 'Переключить 5 / 10 XP',
                    ),
                  ]),
                )),
                const SizedBox(width: 6),
                Expanded(flex: 4, child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: VirilColors.stoneLight.withValues(alpha: .45),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: VirilColors.line),
                  ),
                  child: Row(children: [
                    Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('ПРИОРИТЕТ', style: TextStyle(fontSize: 8, color: VirilColors.muted, letterSpacing: .25)),
                      Text(priority && goalPeriod == 'day' ? 'Включён' : 'Выкл.',
                        maxLines: 1, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                    ])),
                    SizedBox(width: 30, height: 34, child: FittedBox(
                      fit: BoxFit.contain,
                      alignment: Alignment.centerRight,
                      child: Switch(
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        value: priority,
                        activeColor: VirilColors.gold,
                        onChanged: goalPeriod == 'day'
                            ? (value) => setDialogState(() => priority = value) : null,
                      ),
                    )),
                  ]),
                )),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                dateTimeButton(title: 'ДАТА НАЧАЛА', value: dateLabel(plannedStartAt),
                  icon: Icons.play_arrow_rounded, onPressed: () async {
                    final picked = await pickDate(dialogContext, plannedStartAt, isEnd: false);
                    if (picked != null) setDialogState(() => plannedStartAt = picked);
                  }),
                const SizedBox(width: 7),
                dateTimeButton(title: 'ДАТА ЗАВЕРШЕНИЯ', value: dateLabel(plannedEndAt),
                  icon: Icons.flag_outlined, onPressed: () async {
                    final picked = await pickDate(dialogContext, plannedEndAt, isEnd: true);
                    if (picked != null) setDialogState(() => plannedEndAt = picked);
                  }),
              ]),
              const SizedBox(height: 7),
              Row(children: [
                dateTimeButton(title: 'ВРЕМЯ НАЧАЛА', value: timeLabel(plannedStartAt),
                  icon: Icons.schedule_rounded, onPressed: () async {
                    final picked = await pickTime(dialogContext, plannedStartAt, isEnd: false);
                    if (picked != null) setDialogState(() => plannedStartAt = picked);
                  }),
                const SizedBox(width: 7),
                dateTimeButton(title: 'ВРЕМЯ ЗАВЕРШЕНИЯ', value: timeLabel(plannedEndAt),
                  icon: Icons.alarm_rounded, onPressed: () async {
                    final picked = await pickTime(dialogContext, plannedEndAt, isEnd: true);
                    if (picked != null) setDialogState(() => plannedEndAt = picked);
                  }),
              ]),
              if (plannedStartAt != null || plannedEndAt != null)
                Align(alignment: Alignment.centerRight, child: TextButton.icon(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2)),
                  onPressed: () => setDialogState(() {
                    plannedStartAt = null;
                    plannedEndAt = null;
                  }),
                  icon: const Icon(Icons.close_rounded, size: 13),
                  label: const Text('Очистить сроки', style: TextStyle(fontSize: 10)),
                )),
            ]),
          ),

                          ]),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                        child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Отмена')),
            FilledButton(
              onPressed: () async {
                if (controller.text.trim().isEmpty) return;
                final startHasDate = hasCalendarDate(plannedStartAt);
                final endHasDate = hasCalendarDate(plannedEndAt);
                if (startHasDate && endHasDate &&
                    plannedEndAt!.isBefore(DateTime(plannedStartAt!.year,
                      plannedStartAt!.month, plannedStartAt!.day))) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Дата завершения не может быть раньше даты начала')),
                  );
                  return;
                }
                if (!startHasDate && !endHasDate &&
                    plannedStartAt != null && plannedEndAt != null &&
                    !plannedEndAt!.isAfter(plannedStartAt!)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Время завершения должно быть позже времени начала')),
                  );
                  return;
                }
                FocusScope.of(dialogContext).unfocus();
                await Future<void>.delayed(const Duration(milliseconds: 180));
                await VirilStore.instance.addTask(
                  controller.text, 'Личная цель', period: goalPeriod,
                  xpReward: reward, isPriority: goalPeriod == 'day' && priority,
                  plannedStartAt: plannedStartAt, plannedEndAt: plannedEndAt,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Добавить'),
            ),

                        ]),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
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

class _BusinessHandlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFD7E0E9)..style = PaintingStyle.fill..isAntiAlias = true;
    final path = Path()
      ..moveTo(0, size.height * .43)
      ..quadraticBezierTo(size.width * .42, size.height * .25, size.width * .88, size.height * .25)
      ..lineTo(size.width, size.height * .5)
      ..lineTo(size.width * .88, size.height * .75)
      ..quadraticBezierTo(size.width * .42, size.height * .75, 0, size.height * .57)
      ..close();
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(covariant _BusinessHandlePainter oldDelegate) => false;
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
  const _GoalTile({required this.task, required this.number});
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
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: task.isPriority ? VirilColors.gold.withValues(alpha: .12) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: task.isPriority ? Border.all(color: VirilColors.gold.withValues(alpha: .55)) : null,
      ),
      child: Row(children: [
        Container(
          width: 27, height: 27,
          alignment: Alignment.center,
          margin: const EdgeInsets.only(right: 5),
          decoration: BoxDecoration(
            color: VirilColors.gold.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: VirilColors.gold.withValues(alpha: .30)),
          ),
          child: Text('${widget.number}', style: const TextStyle(
            color: VirilColors.gold, fontSize: 12, fontWeight: FontWeight.w900)),
        ),
        if (task.isPriority) const Padding(
          padding: EdgeInsets.only(right: 3),
          child: Icon(Icons.star_rounded, color: VirilColors.gold, size: 17),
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
        if (task.period == 'day') IconButton(
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 28, height: 30),
          padding: EdgeInsets.zero,
          tooltip: task.isPriority ? 'Снять приоритет' : 'Сделать главной целью',
          onPressed: () => store.setPriorityTask(task.id),
          icon: Icon(task.isPriority ? Icons.star_rounded : Icons.star_border_rounded, size: 16,
            color: task.isPriority ? VirilColors.gold : VirilColors.muted),
        ),
        const SizedBox(width: 5),
        Text('${task.xpReward} XP', style: TextStyle(
          color: completedVisual ? VirilColors.ice : VirilColors.muted,
          fontSize: 10, fontWeight: FontWeight.w800,
        )),
        IconButton(
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 30, height: 30),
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
