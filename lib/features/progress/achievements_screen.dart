import 'dart:async';
import '../../core/localization/viril_localizations.dart';
import 'package:flutter/material.dart';
import '../../core/theme/viril_colors.dart';
import '../../core/widgets/viril_coin.dart';
import '../profile/data/global_league_data.dart';
import '../../core/data/viril_store.dart';
import '../habits/data/habit_store.dart';
import '../goals/data/goal_store.dart';

enum _Kind { physical, spiritual, mental, intellectual, general }

class _AchievementGroup {
  const _AchievementGroup({required this.id, required this.title, required this.description, required this.kind, required this.icon, required this.milestones, required this.progress}) : assert(milestones.length == 3);
  final String id, title, description;
  final _Kind kind;
  final IconData icon;
  final List<int> milestones;
  final int Function(VirilStore, HabitStore, GoalStore) progress;
  String achievementId(int index) => '$id:${milestones[index]}';
}
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});
  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  static final List<_AchievementGroup> _groups = [
    _AchievementGroup(id:'activity', title:'Активность', description:'Регулярно возвращайся к развитию', kind:_Kind.physical, icon:Icons.local_fire_department_rounded, milestones:[7,30,120], progress:(s,h,g)=>s.activeDaysCount),
    _AchievementGroup(id:'planner', title:'Планировщик', description:'Выполняй созданные планы', kind:_Kind.general, icon:Icons.checklist_rounded, milestones:[70,300,700], progress:(s,h,g)=>s.completedCount),
    _AchievementGroup(id:'habits', title:'Привычки', description:'Закрепляй полезные действия повторением', kind:_Kind.physical, icon:Icons.repeat_rounded, milestones:[30,150,500], progress:(s,h,g)=>h.totalCompletions),
    _AchievementGroup(id:'goals', title:'Большие цели', description:'Доводи долгосрочные цели до результата', kind:_Kind.general, icon:Icons.flag_rounded, milestones:[5,20,50], progress:(s,h,g)=>g.completedGoals),
    _AchievementGroup(id:'steps', title:'Путь к цели', description:'Продвигайся вперёд небольшими шагами', kind:_Kind.general, icon:Icons.route_rounded, milestones:[25,100,300], progress:(s,h,g)=>g.completedSteps),
    _AchievementGroup(id:'journal', title:'Летопись мыслей', description:'Регулярно записывай мысли и выводы', kind:_Kind.mental, icon:Icons.edit_note_rounded, milestones:[10,50,150], progress:(s,h,g)=>s.journalEntries.length),
    _AchievementGroup(id:'gratitude', title:'Благодарность', description:'Сохраняй записи благодарности', kind:_Kind.spiritual, icon:Icons.favorite_rounded, milestones:[10,50,150], progress:(s,h,g)=>s.gratitudeEntries.length),
    _AchievementGroup(id:'experience', title:'Опыт', description:'Накапливай опыт через последовательные действия', kind:_Kind.intellectual, icon:Icons.bolt_rounded, milestones:[2500,10000,30000], progress:(s,h,g)=>s.xp),
    _AchievementGroup(id:'levels', title:'Уровни Viril', description:'Повышай общий уровень развития', kind:_Kind.general, icon:Icons.trending_up_rounded, milestones:[10,30,75], progress:(s,h,g)=>s.level),
    _AchievementGroup(id:'physical', title:'Физическое развитие', description:'Развивай физическое направление', kind:_Kind.physical, icon:Icons.fitness_center_rounded, milestones:[10,25,50], progress:(s,h,g)=>s.domainLevel('Физическое')),
    _AchievementGroup(id:'mental', title:'Ментальное развитие', description:'Укрепляй ментальное направление', kind:_Kind.mental, icon:Icons.psychology_rounded, milestones:[10,25,50], progress:(s,h,g)=>s.domainLevel('Ментальное')),
    _AchievementGroup(id:'intellectual', title:'Интеллект', description:'Развивай интеллектуальное направление', kind:_Kind.intellectual, icon:Icons.school_rounded, milestones:[10,25,50], progress:(s,h,g)=>s.domainLevel('Интеллект')),
    _AchievementGroup(id:'spiritual', title:'Духовное развитие', description:'Развивай духовное направление', kind:_Kind.spiritual, icon:Icons.self_improvement_rounded, milestones:[10,25,50], progress:(s,h,g)=>s.domainLevel('Духовное')),
    _AchievementGroup(id:'balance', title:'Баланс', description:'Уделяй внимание всем четырём направлениям', kind:_Kind.general, icon:Icons.balance_rounded, milestones:[40,100,180], progress:(s,h,g)=>s.domainLevel('Физическое')+s.domainLevel('Ментальное')+s.domainLevel('Интеллект')+s.domainLevel('Духовное')),
    _AchievementGroup(id:'shop', title:'Коллекционер', description:'Собирай предметы магазина Viril', kind:_Kind.general, icon:Icons.inventory_2_rounded, milestones:[2,5,8], progress:(s,h,g)=>s.purchasedItemsCount),
  ];

  @override
  void initState() {
    super.initState();
    VirilStore.instance.initialize();
    HabitStore.instance.initialize();
    GoalStore.instance.initialize();
  }

  @override
  Widget build(BuildContext context) {
    final store=VirilStore.instance, habits=HabitStore.instance, goals=GoalStore.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([store, habits, goals]),
      builder: (context, _) {
        final list=_groups;
        final unlocked=_groups.fold<int>(0,(sum,group)=>sum+group.milestones.asMap().entries.where((entry)=>store.earnedAchievements.contains(group.achievementId(entry.key))).length);
        return Scaffold(
          appBar: AppBar(title: const Text(context.tr('Твои достижения'))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(colors:[Color(0xFF30291F),Color(0xFF111923)],begin:Alignment.topLeft,end:Alignment.bottomRight),
                  border: Border.all(color:VirilColors.gold.withValues(alpha:.35)),
                ),
                child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  const Text(context.tr('ТВОЙ ПУТЬ МАСТЕРСТВА'),style:TextStyle(color:VirilColors.gold,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.4)),
                  const SizedBox(height:8),
                  Text('$unlocked из ${_groups.length * 3} открыто',style:const TextStyle(fontSize:22,fontWeight:FontWeight.w900)),
                  const SizedBox(height:9),
                  ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:unlocked/(_groups.length * 3),minHeight:7,backgroundColor:VirilColors.line,color:VirilColors.gold)),
                  const SizedBox(height:5),
                  const Text(context.tr('Достижения открываются автоматически по мере твоего прогресса.'),style:TextStyle(color:VirilColors.muted,fontSize:10)),
                ]),
              ),
              const SizedBox(height:16),
              Text('$unlocked / ${list.length * 3} этапов открыто',style:const TextStyle(color:VirilColors.muted,fontSize:11,fontWeight:FontWeight.w700)),
              const SizedBox(height:8),
              for(final group in list) _groupTile(group,store,habits,goals),
            ],
          ),
        );
      },
    );
  }

  Widget _groupTile(_AchievementGroup group,VirilStore store,HabitStore habits,GoalStore goals) {
    final current = group.progress(store, habits, goals);
    final earned = group.milestones.asMap().entries.where((entry) => store.earnedAchievements.contains(group.achievementId(entry.key))).length;
    final nextTarget = group.milestones[earned < 3 ? earned : 2];
    final progress = (current / nextTarget).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color:VirilColors.stone,borderRadius:BorderRadius.circular(16),border:Border.all(color:earned==3?VirilColors.gold.withValues(alpha:.45):VirilColors.line)),
      child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[
          Container(width:40,height:40,decoration:BoxDecoration(shape:BoxShape.circle,color:VirilColors.gold.withValues(alpha:.12)),child:Icon(group.icon,color:VirilColors.gold,size:21)),
          const SizedBox(width:10),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(group.title,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w900)),const SizedBox(height:3),Text(group.description,style:const TextStyle(fontSize:10,color:VirilColors.muted,height:1.3))])),
          Text('$current',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w900)),
        ]),
        const SizedBox(height:12),
        Row(children:[
          for(var i=0;i<3;i++) ...[
            Expanded(child:Column(children:[
              Container(width:30,height:30,decoration:BoxDecoration(shape:BoxShape.circle,color:i<earned?const Color(0xFF43C58A).withValues(alpha:.16):VirilColors.voidBlack,border:Border.all(color:i<earned?const Color(0xFF43C58A):VirilColors.subdued,width:1.4)),child:i<earned?const Icon(Icons.check_rounded,color:Color(0xFF43C58A),size:19):const Icon(Icons.circle_outlined,color:VirilColors.subdued,size:17)),
              const SizedBox(height:5),
              Text(group.milestones[i].toString(),textAlign:TextAlign.center,style:TextStyle(fontSize:9,fontWeight:FontWeight.w800,color:i<earned?const Color(0xFF43C58A):VirilColors.muted)),
              const SizedBox(height:2),
              if(i>=earned) Row(mainAxisAlignment:MainAxisAlignment.center,children:[const VirilCoin(size:12,animate:false),const SizedBox(width:2),const Text('+1',style:TextStyle(fontSize:9,color:VirilColors.gold,fontWeight:FontWeight.w900))]),
            ])),
            if(i<2) Expanded(child:Container(height:2,margin:const EdgeInsets.only(bottom:28),color:i<earned?const Color(0xFF43C58A):VirilColors.line)),
          ],
        ]),
        const SizedBox(height:8),
        ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:earned==3?1:progress,minHeight:4,backgroundColor:VirilColors.line,color:earned==3?const Color(0xFF43C58A):VirilColors.gold)),
        const SizedBox(height:4),
        Text(earned==3?'Все этапы завершены':'Следующий этап: ${nextTarget} · осталось ${(nextTarget-current).clamp(0,nextTarget)}',style:const TextStyle(fontSize:9,color:VirilColors.muted)),
      ]),
    );
  }
}


/// Keeps achievement rewards and milestone notices active across the whole app,
/// not only while the achievements page is open.
class AchievementNotificationHost extends StatefulWidget {
  const AchievementNotificationHost({super.key, required this.child});
  final Widget child;

  @override
  State<AchievementNotificationHost> createState() => _AchievementNotificationHostState();
}

enum _AchievementNoticeKind { achievements, level, epoch }

class _AchievementNotice {
  const _AchievementNotice({
    required this.kind,
    required this.title,
    required this.subtitle,
    this.achievementNames = const [],
    this.coinCount = 0,
  });

  final _AchievementNoticeKind kind;
  final String title;
  final String subtitle;
  final List<String> achievementNames;
  final int coinCount;

  Duration get duration => kind == _AchievementNoticeKind.epoch
      ? const Duration(milliseconds: 5600)
      : kind == _AchievementNoticeKind.level
          ? const Duration(milliseconds: 3900)
          : const Duration(milliseconds: 4700);
}

class _AchievementNotificationHostState extends State<AchievementNotificationHost> {
  final _store = VirilStore.instance;
  final _habits = HabitStore.instance;
  final _goals = GoalStore.instance;
  final List<_AchievementNotice> _queue = [];
  _AchievementNotice? _activeNotice;
  Timer? _dismissTimer;
  Timer? _nextTimer;
  bool _ready = false;
  bool _checking = false;
  bool _checkAgain = false;
  int _lastLevel = 1;
  int _lastEpoch = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await Future.wait([
      _store.initialize(),
      _habits.initialize(),
      _goals.initialize(),
    ]);
    if (!mounted) return;
    _lastLevel = _store.level;
    _lastEpoch = _epochForXp(_store.xp);
    _store.addListener(_onProgressChanged);
    _habits.addListener(_onProgressChanged);
    _goals.addListener(_onProgressChanged);
    _ready = true;
    await _runChecks(showNotices: false);
  }

  int _epochForXp(int xp) => GlobalLeagueData.epochIndexForLeague(
    GlobalLeagueData.leagueIndexForXp(xp),
  );

  void _onProgressChanged() {
    if (!_ready || !mounted) return;
    if (_checking) {
      _checkAgain = true;
      return;
    }
    _runChecks(showNotices: true);
  }

  Future<void> _runChecks({required bool showNotices}) async {
    if (_checking) {
      _checkAgain = true;
      return;
    }
    _checking = true;
    var announce = showNotices;
    do {
      _checkAgain = false;
      final level = _store.level;
      final epoch = _epochForXp(_store.xp);

      if (announce && level > _lastLevel) {
        if (epoch > _lastEpoch) {
          final data = GlobalLeagueData.epochs[epoch];
          _enqueue(_AchievementNotice(
            kind: _AchievementNoticeKind.epoch,
            title: data.name,
            subtitle: data.subtitle,
          ));
        } else {
          _enqueue(_AchievementNotice(
            kind: _AchievementNoticeKind.level,
            title: 'НОВЫЙ УРОВЕНЬ',
            subtitle: 'Ты достиг ${level}-го уровня Viril',
          ));
        }
      }
      _lastLevel = level;
      _lastEpoch = epoch;

      final newlyUnlocked = <String>[];
      for (final group in _AchievementsScreenState._groups) {
        final current = group.progress(_store, _habits, _goals);
        final earned = group.milestones.asMap().entries.where((entry) => _store.earnedAchievements.contains(group.achievementId(entry.key))).length;
        if (earned >= 3) continue;
        final target = group.milestones[earned];
        if (current >= target) {
          final id = group.achievementId(earned);
          final wasAwarded = await _store.awardAchievement(id);
          if (wasAwarded) newlyUnlocked.add('${group.title} · $target');
        }
      }
      if (announce && newlyUnlocked.isNotEmpty) {
        _enqueue(_AchievementNotice(
          kind: _AchievementNoticeKind.achievements,
          title: newlyUnlocked.length == 1 ? 'ДОСТИЖЕНИЕ ОТКРЫТО' : 'НОВЫЕ ДОСТИЖЕНИЯ',
          subtitle: 'Получено V-Coin: +${newlyUnlocked.length}',
          achievementNames: newlyUnlocked,
          coinCount: newlyUnlocked.length,
        ));
      }
      announce = showNotices;
    } while (_checkAgain && mounted);
    _checking = false;
  }

  void _enqueue(_AchievementNotice notice) {
    if (!mounted) return;
    _queue.add(notice);
    if (_activeNotice == null) _showNextNotice();
  }

  void _showNextNotice() {
    if (!mounted || _queue.isEmpty) return;
    setState(() => _activeNotice = _queue.removeAt(0));
    _scheduleNoticeDismissal();
  }

  void _scheduleNoticeDismissal() {
    _dismissTimer?.cancel();
    _dismissTimer = Timer(_activeNotice?.duration ?? const Duration(seconds: 4), _dismissActiveNotice);
  }

  void _dismissActiveNotice() {
    if (!mounted || _activeNotice == null) return;
    _dismissTimer?.cancel();
    setState(() => _activeNotice = null);
    _nextTimer?.cancel();
    _nextTimer = Timer(const Duration(milliseconds: 420), _showNextNotice);
  }

  @override
  void dispose() {
    _store.removeListener(_onProgressChanged);
    _habits.removeListener(_onProgressChanged);
    _goals.removeListener(_onProgressChanged);
    _dismissTimer?.cancel();
    _nextTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      Positioned(
        top: MediaQuery.paddingOf(context).top + 10,
        left: 14,
        right: 14,
        child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            reverseDuration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, -.22), end: Offset.zero).animate(animation),
                child: ScaleTransition(scale: animation, child: child),
              ),
            ),
            child: _activeNotice == null
                ? const SizedBox.shrink(key: ValueKey('empty-notice'))
                : Dismissible(
                    key: ValueKey('${_activeNotice!.kind}-${_activeNotice!.title}-${_activeNotice!.achievementNames.length}'),
                    direction: DismissDirection.up,
                    dismissThresholds: const {DismissDirection.up: .18},
                    resizeDuration: const Duration(milliseconds: 180),
                    onDismissed: (_) => _dismissActiveNotice(),
                    child: GestureDetector(
                      onVerticalDragEnd: (details) {
                        if ((details.primaryVelocity ?? 0) < -180) _dismissActiveNotice();
                      },
                      child: _NoticeCard(
                        notice: _activeNotice!,
                      ),
                    ),
                  ),
          ),
      ),
    ],
  );
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice});
  final _AchievementNotice notice;

  @override
  Widget build(BuildContext context) {
    final epoch = notice.kind == _AchievementNoticeKind.epoch;
    final level = notice.kind == _AchievementNoticeKind.level;
    final accent = epoch ? const Color(0xFFFFD98A) : VirilColors.gold;
    return Container(
      constraints: const BoxConstraints(maxWidth: 520),
      padding: EdgeInsets.all(epoch ? 19 : 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(epoch ? 23 : 18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: epoch
              ? const [Color(0xFF40311F), Color(0xFF172235), Color(0xFF090E17)]
              : const [Color(0xFF30291F), Color(0xFF17212D), Color(0xFF0B111A)],
        ),
        border: Border.all(color: accent.withValues(alpha: epoch ? .85 : .55), width: epoch ? 1.5 : 1),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: epoch ? .28 : .16), blurRadius: epoch ? 30 : 20, spreadRadius: 1),
          const BoxShadow(color: Color(0x99000000), blurRadius: 22, offset: Offset(0, 9)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: epoch ? 48 : 40,
              height: epoch ? 48 : 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: .13),
                border: Border.all(color: accent.withValues(alpha: .48)),
              ),
              child: Icon(
                epoch ? Icons.auto_awesome_rounded : level ? Icons.military_tech_rounded : Icons.emoji_events_rounded,
                color: accent,
                size: epoch ? 27 : 22,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notice.title, style: TextStyle(color: accent, fontSize: epoch ? 12 : 10, fontWeight: FontWeight.w900, letterSpacing: 1.15)),
                const SizedBox(height: 4),
                Text(notice.subtitle, style: const TextStyle(color: VirilColors.text, fontSize: 12, fontWeight: FontWeight.w700, height: 1.35)),
              ],
            )),
            if (notice.coinCount > 0) ...[
              const SizedBox(width: 8),
              Column(children: [
                const VirilCoin(size: 25, animate: false),
                const SizedBox(height: 2),
                Text('+ ${notice.coinCount}', style: const TextStyle(color: VirilColors.gold, fontSize: 11, fontWeight: FontWeight.w900)),
              ]),
            ],
          ]),
          if (notice.achievementNames.isNotEmpty) ...[
            const SizedBox(height: 11),
            Container(
              constraints: const BoxConstraints(maxHeight: 150),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .20),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VirilColors.line.withValues(alpha: .7)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final name in notice.achievementNames)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(children: [
                          Icon(Icons.check_circle_rounded, color: accent, size: 13),
                          const SizedBox(width: 7),
                          Expanded(child: Text(name, style: const TextStyle(color: VirilColors.text, fontSize: 10, fontWeight: FontWeight.w700))),
                        ]),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (epoch) ...[
            const SizedBox(height: 10),
            Row(children: [
              Icon(Icons.stars_rounded, color: accent.withValues(alpha: .9), size: 15),
              const SizedBox(width: 6),
              Text(context.tr('НОВАЯ ГЛАВА ТВОЕГО ПУТИ'), style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            ]),
          ],
        ],
      ),
    );
  }
}
