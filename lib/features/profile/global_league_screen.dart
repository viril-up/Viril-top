import 'package:flutter/material.dart';
import '../../core/localization/viril_localizations.dart';

import '../../core/data/viril_store.dart';
import '../../core/theme/viril_colors.dart';
import '../viril_identity/presentation/public_profile_screen.dart';
import 'data/season_league_service.dart';
import 'league_path_screen.dart';

class GlobalLeagueScreen extends StatefulWidget {
  const GlobalLeagueScreen({super.key});
  @override
  State<GlobalLeagueScreen> createState() => _GlobalLeagueScreenState();
}

class _GlobalLeagueScreenState extends State<GlobalLeagueScreen> {
  int tab = 0;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _players = [];
  Map<String, dynamic>? _myResult;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final reward = await SeasonLeagueService.claimSeasonRewards();
      if (reward > 0) await VirilStore.instance.addVcoins(reward);
      final results = await Future.wait([
        SeasonLeagueService.loadLeaderboard(),
        SeasonLeagueService.loadMyResult(),
      ]);
      if (!mounted) return;
      setState(() {
        _players = results[0] as List<Map<String, dynamic>>;
        _myResult = results[1] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Не удалось загрузить мировой рейтинг. Проверь подключение и повтори попытку.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().toUtc();
    final nextMonth = DateTime.utc(now.year, now.month + 1, 1);
    final daysLeft = nextMonth.difference(now).inDays;
    final start = _myResult?['season_start']?.toString();
    final seasonLabel = start != null && start.length >= 7
        ? '${_month(int.tryParse(start.substring(5, 7)) ?? now.month)} ${start.substring(0, 4)}'
        : '${_month(now.month)} ${now.year}';

    return Scaffold(
      appBar: AppBar(
        title: const Text(context.tr('Глобальная лига')),
        actions: [
          IconButton(onPressed: _load, tooltip: 'Обновить рейтинг',
              icon: const Icon(Icons.refresh_rounded, color: VirilColors.ice)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.cloud_off_rounded, color: VirilColors.muted, size: 38),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center,
                        style: const TextStyle(color: VirilColors.muted, height: 1.5)),
                    const SizedBox(height: 14),
                    FilledButton(onPressed: _load, child: const Text(context.tr('Повторить'))),
                  ]),
                ))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      _seasonHeader(seasonLabel, daysLeft),
                      const SizedBox(height: 14),
                      _podium(),
                      const SizedBox(height: 14),
                      _rewards(),
                      const SizedBox(height: 17),
                      Row(children: [
                        _Tab(label: 'ТОП-50 МИРА', selected: tab == 0,
                            onTap: () => setState(() => tab = 0)),
                        const SizedBox(width: 8),
                        _Tab(label: 'МОЙ РЕЗУЛЬТАТ', selected: tab == 1,
                            onTap: () => setState(() => tab = 1)),
                      ]),
                      const SizedBox(height: 13),
                      if (tab == 0) _leaderboardList(),
                      if (tab == 1) _myResultCard(),
                      const SizedBox(height: 16),
                      _pathButton(context),
                    ],
                  ),
                ),
    );
  }

  Widget _seasonHeader(String label, int daysLeft) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: VirilColors.stone,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: VirilColors.line),
    ),
    child: Row(children: [
      Container(
        width: 43, height: 43,
        decoration: BoxDecoration(shape: BoxShape.circle,
          color: VirilColors.gold.withValues(alpha: .12),
          border: Border.all(color: VirilColors.gold.withValues(alpha: .5))),
        child: const Icon(Icons.public_rounded, color: VirilColors.gold),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('СЕЗОН · $label', style: const TextStyle(
          color: VirilColors.gold, fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        const Text(context.tr('Рейтинг обновляется каждый календарный месяц'),
          style: TextStyle(color: VirilColors.muted, fontSize: 10)),
      ])),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('$daysLeft', style: const TextStyle(color: VirilColors.ice, fontSize: 22, fontWeight: FontWeight.w900)),
        const Text(context.tr('ДНЕЙ'), style: TextStyle(color: VirilColors.muted, fontSize: 8, letterSpacing: 1)),
      ]),
    ]),
  );

  Widget _podium() {
    final first = _playerAt(1);
    final second = _playerAt(2);
    final third = _playerAt(3);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 17, 12, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF342D20), Color(0xFF171923), Color(0xFF11151F)]),
        border: Border.all(color: VirilColors.gold.withValues(alpha: .55)),
      ),
      child: Column(children: [
        const Text(context.tr('ЗАЛ СЛАВЫ · ТЕКУЩИЙ СЕЗОН'), style: TextStyle(
          color: VirilColors.gold, fontSize: 10, letterSpacing: 1.7, fontWeight: FontWeight.w900)),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: _PodiumPlayer(player: second, rank: 2,
            height: 104, color: const Color(0xFFB7C0C9), onTap: () => _openPlayer(second))),
          Expanded(child: _PodiumPlayer(player: first, rank: 1,
            height: 137, color: VirilColors.gold, onTap: () => _openPlayer(first))),
          Expanded(child: _PodiumPlayer(player: third, rank: 3,
            height: 88, color: const Color(0xFFB9784E), onTap: () => _openPlayer(third))),
        ]),
      ]),
    );
  }

  Map<String, dynamic>? _playerAt(int rank) {
    for (final player in _players) {
      if ((player['rank_no'] as num?)?.toInt() == rank) return player;
    }
    return null;
  }

  Widget _rewards() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    decoration: BoxDecoration(
      color: VirilColors.stone,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: VirilColors.line),
    ),
    child: Row(children: [
      Expanded(child: _rewardItem(1, 30, VirilColors.gold)),
      Container(width: 1, height: 38, color: VirilColors.line),
      Expanded(child: _rewardItem(2, 20, const Color(0xFFB7C0C9))),
      Container(width: 1, height: 38, color: VirilColors.line),
      Expanded(child: _rewardItem(3, 10, const Color(0xFFB9784E))),
    ]),
  );

  Widget _rewardItem(int place, int coins, Color color) => Column(children: [
    Text('$place МЕСТО', style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900)),
    const SizedBox(height: 4),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.toll_rounded, color: VirilColors.gold, size: 15),
      const SizedBox(width: 4),
      Text('$coins V-Coin', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
    ]),
  ]);

  Widget _leaderboardList() {
    final rest = _players.where((p) => ((p['rank_no'] as num?)?.toInt() ?? 0) > 3).toList();
    if (_players.isEmpty) {
      return _empty('Пока нет участников сезона',
        'Как только игроки начнут зарабатывать сезонный XP, здесь появится мировой рейтинг.');
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 8),
      decoration: BoxDecoration(
        color: VirilColors.stone,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VirilColors.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text(context.tr('МЕСТО · ИГРОК'), style: TextStyle(
            color: VirilColors.muted, fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w900))),
          Text(context.tr('СЕЗОННЫЙ XP'), style: TextStyle(
            color: VirilColors.muted, fontSize: 9, letterSpacing: .7, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 8),
        for (final player in rest) _leaderRow(player),
        if (_players.length < 50)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text('Показано участников: ${_players.length} из 50',
              style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
          ),
      ]),
    );
  }

  Widget _leaderRow(Map<String, dynamic> player) {
    final rank = (player['rank_no'] as num?)?.toInt() ?? 0;
    final xp = (player['season_xp'] as num?)?.toInt() ?? 0;
    final nickname = (player['nickname'] ?? 'Игрок Viril').toString();
    return InkWell(
      onTap: () => _openPlayer(player),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          SizedBox(width: 27, child: Text('$rank',
            style: const TextStyle(color: VirilColors.muted, fontWeight: FontWeight.w900, fontSize: 12))),
          _avatar(player, 37),
          const SizedBox(width: 10),
          Expanded(child: Text(nickname, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
          Text('$xp XP', style: const TextStyle(color: VirilColors.gold, fontSize: 12, fontWeight: FontWeight.w900)),
          const SizedBox(width: 3),
          const Icon(Icons.chevron_right_rounded, color: VirilColors.muted, size: 17),
        ]),
      ),
    );
  }

  Widget _myResultCard() {
    final result = _myResult;
    if (result == null) {
      return _empty('Личный результат появится после первого XP',
        'Выполни задачу или отметь привычку — заработанный XP попадёт в текущий сезон.');
    }
    final xp = (result['season_xp'] as num?)?.toInt() ?? 0;
    final carried = (result['carried_xp'] as num?)?.toInt() ?? 0;
    final rank = (result['rank_no'] as num?)?.toInt() ?? 0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: VirilColors.stone,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VirilColors.gold.withValues(alpha: .35)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(context.tr('ТВОЙ РЕЗУЛЬТАТ В СЕЗОНЕ'), style: TextStyle(
          color: VirilColors.gold, fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 10)),
        const SizedBox(height: 16),
        _resultLine('Место в рейтинге', rank > 0 ? '#$rank' : '—'),
        _resultLine('Сезонный XP', '$xp XP'),
        _resultLine('Перенесено из прошлого сезона', '$carried XP'),
        _resultLine('Общий XP профиля', '${VirilStore.instance.xp} XP'),
        const SizedBox(height: 8),
        const Text('В новый месяц переносится не более 100 сезонных XP. Общий прогресс, уровень и достижения остаются без изменений.',
          style: TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.5)),
      ]),
    );
  }

  Widget _resultLine(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(color: VirilColors.muted, fontSize: 11))),
      Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
    ]),
  );

  Widget _pathButton(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(17),
    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaguePathScreen())),
    child: Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        gradient: const LinearGradient(colors: [Color(0xFF332C20), Color(0xFF191B25)]),
        border: Border.all(color: VirilColors.gold.withValues(alpha: .6)),
      ),
      child: Row(children: [
        Container(width: 43, height: 43,
          decoration: BoxDecoration(shape: BoxShape.circle,
            color: VirilColors.gold.withValues(alpha: .12),
            border: Border.all(color: VirilColors.gold.withValues(alpha: .6))),
          child: const Icon(Icons.route_rounded, color: VirilColors.gold)),
        const SizedBox(width: 12),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('ПУТЬ 60 ГЛОБАЛЬНЫХ ЛИГ'), style: TextStyle(
            color: VirilColors.gold, fontSize: 10, letterSpacing: .9, fontWeight: FontWeight.w900)),
          SizedBox(height: 4),
          Text(context.tr('5 эпох · 180 уровней · твой общий прогресс'), style: TextStyle(
            color: VirilColors.muted, fontSize: 9)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, color: VirilColors.gold, size: 15),
      ]),
    ),
  );

  Widget _empty(String title, String body) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: VirilColors.stone,
      borderRadius: BorderRadius.circular(18), border: Border.all(color: VirilColors.line)),
    child: Column(children: [
      const Icon(Icons.emoji_events_rounded, color: VirilColors.gold, size: 35),
      const SizedBox(height: 12),
      Text(title, textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
      const SizedBox(height: 7),
      Text(body, textAlign: TextAlign.center,
        style: const TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5)),
    ]),
  );

  Widget _avatar(Map<String, dynamic>? player, double size) {
    final url = (player?['avatar_url'] ?? '').toString();
    final index = (player?['avatar_index'] as num?)?.toInt() ?? 0;
    const icons = <IconData>[
      Icons.psychology_rounded, Icons.auto_awesome_rounded, Icons.fitness_center_rounded,
      Icons.self_improvement_rounded, Icons.menu_book_rounded, Icons.school_rounded,
      Icons.lightbulb_rounded, Icons.explore_rounded, Icons.shield_rounded, Icons.bolt_rounded,
      Icons.favorite_rounded, Icons.spa_rounded, Icons.track_changes_rounded,
      Icons.military_tech_rounded, Icons.waves_rounded, Icons.rocket_launch_rounded,
      Icons.nights_stay_rounded, Icons.public_rounded, Icons.diamond_rounded, Icons.emoji_events_rounded,
    ];
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF111720),
        border: Border.all(color: VirilColors.line)),
      child: ClipOval(
        child: url.startsWith('https://')
          ? Image.network(url, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Icon(icons[index.clamp(0, icons.length - 1).toInt()], color: VirilColors.gold, size: size * .55))
          : Icon(icons[index.clamp(0, icons.length - 1)], color: VirilColors.gold, size: size * .55),
      ),
    );
  }

  void _openPlayer(Map<String, dynamic>? player) {
    if (player == null) return;
    final userId = (player['user_id'] ?? '').toString();
    if (userId.isEmpty) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) =>
      PublicProfileScreen(person: Map<String, dynamic>.from(player))));
  }

  static String _month(int month) => const [
    'ЯНВАРЬ','ФЕВРАЛЬ','МАРТ','АПРЕЛЬ','МАЙ','ИЮНЬ',
    'ИЮЛЬ','АВГУСТ','СЕНТЯБРЬ','ОКТЯБРЬ','НОЯБРЬ','ДЕКАБРЬ'
  ][(month - 1).clamp(0, 11).toInt()];

}

class _PodiumPlayer extends StatelessWidget {
  const _PodiumPlayer({required this.player, required this.rank, required this.height,
    required this.color, required this.onTap});
  final Map<String, dynamic>? player;
  final int rank;
  final int height;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nickname = (player?['nickname'] ?? 'Ожидание').toString();
    final xp = (player?['season_xp'] as num?)?.toInt() ?? 0;
    final url = (player?['avatar_url'] ?? '').toString();
    final avatarIndex = (player?['avatar_index'] as num?)?.toInt() ?? 0;
    const avatarIcons = <IconData>[
      Icons.psychology_rounded, Icons.auto_awesome_rounded, Icons.fitness_center_rounded,
      Icons.self_improvement_rounded, Icons.menu_book_rounded, Icons.school_rounded,
      Icons.lightbulb_rounded, Icons.explore_rounded, Icons.shield_rounded, Icons.bolt_rounded,
      Icons.favorite_rounded, Icons.spa_rounded, Icons.track_changes_rounded,
      Icons.military_tech_rounded, Icons.waves_rounded, Icons.rocket_launch_rounded,
      Icons.nights_stay_rounded, Icons.public_rounded, Icons.diamond_rounded, Icons.emoji_events_rounded,
    ];
    final avatar = Container(
      width: rank == 1 ? 53 : 45, height: rank == 1 ? 53 : 45,
      decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF111720),
        border: Border.all(color: color, width: 1.6)),
      child: ClipOval(child: url.startsWith('https://')
        ? Image.network(url, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(avatarIcons[avatarIndex.clamp(0, avatarIcons.length - 1).toInt()], color: color))
        : Icon(avatarIcons[avatarIndex.clamp(0, avatarIcons.length - 1)], color: color)),
    );

    return InkWell(
      onTap: player == null ? null : onTap,
      borderRadius: BorderRadius.circular(13),
      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        Icon(Icons.emoji_events_rounded, color: color, size: rank == 1 ? 29 : 23),
        const SizedBox(height: 5),
        avatar,
        const SizedBox(height: 6),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(nickname, maxLines: 1, overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900))),
        Text(player == null ? '—' : '$xp XP', style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900)),
        const SizedBox(height: 7),
        Container(height: height.toDouble(), margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: .38), color.withValues(alpha: .08)]),
            border: Border.all(color: color.withValues(alpha: .65))),
          child: Center(child: Text('$rank',
            style: TextStyle(color: color, fontSize: 27, fontWeight: FontWeight.w900)))),
      ]),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(child: InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(height: 45, alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? VirilColors.gold.withValues(alpha: .16) : VirilColors.stone,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: selected ? VirilColors.gold : VirilColors.line)),
      child: Text(label, textAlign: TextAlign.center,
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900,
          color: selected ? VirilColors.gold : VirilColors.muted))),
  ));
}
