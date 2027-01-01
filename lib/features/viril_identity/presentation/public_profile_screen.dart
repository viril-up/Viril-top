import 'package:flutter/material.dart';
import '../../../core/localization/viril_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/supabase_service.dart';
import '../../../core/theme/viril_colors.dart';
import '../../profile/data/league_data.dart';
import '../../profile/widgets/profile_frame.dart';

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({super.key, required this.person});
  final Map<String, dynamic> person;

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  Map<String, dynamic> _profile = {};
  Map<String, dynamic> _stats = {};
  bool _loading = true;
  bool _isFriend = false;
  bool _requestSent = false;
  bool _sendingRequest = false;
  String? _error;

  SupabaseClient get _db => SupabaseService.client;
  String? get _myId => _db.auth.currentUser?.id;
  String get _userId => (widget.person['user_id'] ?? '').toString();
  bool get _isOwnProfile => _myId != null && _myId == _userId;

  static const _avatarIcons = <IconData>[
    Icons.psychology_rounded, Icons.auto_awesome_rounded, Icons.fitness_center_rounded,
    Icons.self_improvement_rounded, Icons.menu_book_rounded, Icons.school_rounded,
    Icons.lightbulb_rounded, Icons.explore_rounded, Icons.shield_rounded,
    Icons.bolt_rounded, Icons.favorite_rounded, Icons.spa_rounded,
    Icons.track_changes_rounded, Icons.military_tech_rounded, Icons.waves_rounded,
    Icons.rocket_launch_rounded, Icons.nights_stay_rounded, Icons.public_rounded,
    Icons.diamond_rounded, Icons.emoji_events_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_userId.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Не удалось определить пользователя.';
      });
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final profileRow = await _db.from('profiles')
          .select('user_id,public_id,nickname,full_name,avatar_url')
          .eq('user_id', _userId).maybeSingle();
      Map<String, dynamic>? statsRow;
      try {
        statsRow = await _db.from('viril_public_profiles')
            .select('nickname,bio,avatar_index,frame_index,xp,level,league_number,league_name,epoch_number,epoch_name,active_days,completed_tasks,completed_goals,completed_steps,habit_completions,achievement_count,achievements,updated_at')
            .eq('user_id', _userId).maybeSingle();
      } catch (_) {
        // The public stats migration may not have been applied yet; keep basic profile viewing available.
        statsRow = null;
      }

      var isFriend = false;
      var requestSent = false;
      final myId = _myId;
      if (myId != null && myId != _userId) {
        final low = myId.compareTo(_userId) < 0 ? myId : _userId;
        final high = myId.compareTo(_userId) < 0 ? _userId : myId;
        final friendship = await _db.from('friendships')
            .select('user_low').eq('user_low', low).eq('user_high', high).limit(1);
        isFriend = (friendship as List).isNotEmpty;
        if (!isFriend) {
          final request = await _db.from('friend_requests')
              .select('id').eq('requester_id', myId)
              .eq('recipient_id', _userId).eq('status', 'pending').limit(1);
          requestSent = (request as List).isNotEmpty;
        }
      }
      if (!mounted) return;
      setState(() {
        _profile = {
          ...widget.person,
          if (profileRow != null) ...Map<String, dynamic>.from(profileRow),
        };
        _stats = statsRow == null ? {} : Map<String, dynamic>.from(statsRow);
        _isFriend = isFriend;
        _requestSent = requestSent;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Не удалось загрузить профиль. Проверь подключение и повтори попытку.';
      });
    }
  }

  Future<void> _addFriend() async {
    if (_sendingRequest || _myId == null || _isOwnProfile) return;
    setState(() => _sendingRequest = true);
    try {
      await _db.rpc('viril_send_friend_request', params: {'p_recipient_id': _userId});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(context.tr('Заявка отправлена. После подтверждения вы станете друзьями.'))),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().contains('Already friends')
          ? 'Вы уже друзья.'
          : error.toString().contains('already pending')
              ? 'Заявка уже отправлена.'
              : 'Не удалось отправить заявку. Попробуй ещё раз.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _sendingRequest = false);
    }
  }

  int _number(String key, {int fallback = 0}) =>
      (_stats[key] as num?)?.toInt() ?? fallback;

  @override
  Widget build(BuildContext context) {
    final nickname = (_stats['nickname'] ?? _profile['full_name'] ??
        _profile['nickname'] ?? 'Пользователь').toString();
    final publicId = (_profile['public_id'] ?? '').toString();
    final xp = _number('xp');
    final level = _number('level', fallback: LeagueSystem.globalLevelForXp(xp));
    final league = LeagueSystem.forXp(xp);
    final achievements = (_stats['achievements'] is List)
        ? (_stats['achievements'] as List).map((e) => e.toString()).toList()
        : <String>[];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(context.tr('Профиль участника'),
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
        actions: [
          IconButton(onPressed: _load, tooltip: 'Обновить',
              icon: const Icon(Icons.refresh_rounded, color: VirilColors.ice)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.cloud_off_rounded, size: 38, color: VirilColors.muted),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center,
                        style: const TextStyle(color: VirilColors.muted, height: 1.5)),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _load, child: const Text(context.tr('Повторить'))),
                  ]),
                ))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                  children: [
                    _hero(nickname, publicId),
                    const SizedBox(height: 12),
                    if (!_isOwnProfile) _friendAction(),
                    if (!_isOwnProfile) const SizedBox(height: 12),
                    _sectionCard(
                      title: 'ПОКАЗАТЕЛИ ПУТИ',
                      child: Column(children: [
                        Row(children: [
                          Expanded(child: _metric('$xp', 'ОБЩИЙ ОПЫТ', Icons.bolt_rounded, VirilColors.gold)),
                          const SizedBox(width: 8),
                          Expanded(child: _metric('$level', 'УРОВЕНЬ', Icons.trending_up_rounded, VirilColors.ice)),
                        ]),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(child: _metric('${_number('active_days')}', 'АКТИВНЫХ ДНЕЙ', Icons.local_fire_department_rounded, VirilColors.lava)),
                          const SizedBox(width: 8),
                          Expanded(child: _metric('${_number('completed_tasks')}', 'ВЫПОЛНЕНО ЗАДАЧ', Icons.task_alt_rounded, VirilColors.ice)),
                        ]),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(child: _metric('${_number('completed_goals')}', 'ЗАВЕРШЕНО ЦЕЛЕЙ', Icons.flag_rounded, VirilColors.gold)),
                          const SizedBox(width: 8),
                          Expanded(child: _metric('${_number('habit_completions')}', 'ОТМЕТОК ПРИВЫЧЕК', Icons.repeat_rounded, VirilColors.violet)),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    _leagueCard(league, xp),
                    const SizedBox(height: 12),
                    _sectionCard(
                      title: 'ДОСТИЖЕНИЯ',
                      trailing: Text('${achievements.length}',
                          style: const TextStyle(color: VirilColors.gold, fontWeight: FontWeight.w900)),
                      child: achievements.isEmpty
                          ? const Text(context.tr('Первые награды ещё впереди.'),
                              style: TextStyle(color: VirilColors.muted, fontSize: 12))
                          : Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                for (final item in achievements)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: VirilColors.gold.withValues(alpha: .10),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: VirilColors.gold.withValues(alpha: .28)),
                                    ),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                                      const Icon(Icons.workspace_premium_rounded,
                                          color: VirilColors.gold, size: 14),
                                      const SizedBox(width: 6),
                                      Text(item, style: const TextStyle(
                                          color: VirilColors.text, fontSize: 10, fontWeight: FontWeight.w800)),
                                    ]),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 12),
                    _sectionCard(
                      title: 'ДОПОЛНИТЕЛЬНЫЙ ПРОГРЕСС',
                      child: Column(children: [
                        _progressLine('Шаги долгосрочных целей', _number('completed_steps')),
                        const SizedBox(height: 12),
                        _progressLine('Отметки привычек', _number('habit_completions')),
                        const SizedBox(height: 12),
                        _progressLine('Активные дни', _number('active_days')),
                      ]),
                    ),
                    if (_stats.isEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(context.tr('Этот участник ещё не опубликовал статистику развития. Данные появятся после синхронизации его прогресса.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.45)),
                    ],
                    const SizedBox(height: 12),
                    Center(child: Text(
                      'VIRIL ID  ${publicId.isEmpty ? '—' : publicId}',
                      style: const TextStyle(color: VirilColors.muted, fontSize: 9,
                          letterSpacing: 1.4, fontWeight: FontWeight.w800),
                    )),
                  ],
                ),
    );
  }

  Widget _hero(String nickname, String publicId) {
    final bio = (_stats['bio'] ?? '').toString();
    final avatarIndex = (_stats['avatar_index'] as num?)?.toInt() ?? 0;
    final frameIndex = (_stats['frame_index'] as num?)?.toInt() ?? -1;
    final avatarUrl = (_profile['avatar_url'] ?? '').toString();
    final icon = avatarIndex < 0 ? null : _avatarIcons[avatarIndex.clamp(0, _avatarIcons.length - 1).toInt()];
    final avatar = SizedBox(
      width: 92,
      height: 92,
      child: frameIndex >= 0
          ? ProfileFrame(frameIndex: frameIndex, size: 92, child: _avatarContent(avatarUrl, icon))
          : DecoratedBox(
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF111720)),
              child: Center(child: _avatarContent(avatarUrl, icon)),
            ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF263B52), Color(0xFF141E2A), Color(0xFF0B1017)]),
        border: Border.all(color: VirilColors.chartBlue.withValues(alpha: .32)),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 22, offset: Offset(0, 9))],
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.auto_awesome_rounded, color: VirilColors.gold, size: 13),
          const SizedBox(width: 6),
          const Text(context.tr('VIRIL IDENTITY'), style: TextStyle(
              color: VirilColors.gold, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 15),
        avatar,
        const SizedBox(height: 12),
        Text(nickname, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text('@${(_stats['nickname'] ?? _profile['nickname'] ?? 'member').toString()}',
            style: const TextStyle(color: VirilColors.chartBlueLight, fontSize: 12, fontWeight: FontWeight.w700)),
        if (publicId.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text('УНИКАЛЬНЫЙ ID  $publicId',
              style: const TextStyle(color: VirilColors.muted, fontSize: 9, letterSpacing: 1)),
        ],
        if (bio.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('«$bio»', textAlign: TextAlign.center,
              style: const TextStyle(color: VirilColors.text, fontSize: 12, height: 1.45,
                  fontStyle: FontStyle.italic)),
        ],
      ]),
    );
  }

  Widget _avatarContent(String url, IconData? icon) {
    if (url.startsWith('https://')) {
      return ClipOval(child: Image.network(url, width: 78, height: 78, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _avatarFallback(icon)));
    }
    return _avatarFallback(icon);
  }

  Widget _avatarFallback(IconData? icon) => Container(
    width: 78,
    height: 78,
    alignment: Alignment.center,
    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF111720)),
    child: icon == null
        ? const Icon(Icons.person_rounded, color: VirilColors.muted, size: 38)
        : Icon(icon, color: VirilColors.gold, size: 39),
  );

  Widget _friendAction() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: VirilColors.stone,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: VirilColors.line),
    ),
    child: Row(children: [
      Expanded(child: Text(
        _isFriend ? 'Вы друзья' : _requestSent ? 'Заявка отправлена' : 'Добавь участника в свой круг',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      )),
      if (_isFriend)
        const Icon(Icons.verified_rounded, color: VirilColors.ice)
      else
        FilledButton.icon(
          onPressed: _requestSent || _sendingRequest ? null : _addFriend,
          icon: _sendingRequest
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.person_add_alt_1_rounded, size: 16),
          label: Text(_requestSent ? 'Ожидание' : 'В друзья'),
          style: FilledButton.styleFrom(backgroundColor: VirilColors.gold, foregroundColor: VirilColors.black),
        ),
    ]),
  );

  Widget _leagueCard(LeagueDefinition league, int xp) {
    final progress = (xp % 300) / 300;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF332B20), Color(0xFF171B22), Color(0xFF10151D)]),
        border: Border.all(color: VirilColors.gold.withValues(alpha: .35)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(context.tr('ГЛОБАЛЬНАЯ ЛИГА'), style: TextStyle(
            color: VirilColors.gold, fontSize: 9, letterSpacing: 1.6, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(shape: BoxShape.circle,
                color: VirilColors.gold.withValues(alpha: .12),
                border: Border.all(color: VirilColors.gold.withValues(alpha: .55))),
            child: const Icon(Icons.military_tech_rounded, color: VirilColors.gold, size: 27),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(league.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: VirilColors.gold)),
            Text('Лига ${league.number} из 60 · Уровень ${LeagueSystem.globalLevelForXp(xp)}',
                style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
          ])),
          Text('ЭПОХА ${league.epochNumber}', style: const TextStyle(
              color: VirilColors.ice, fontSize: 9, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 12),
        Text(league.epochName, style: const TextStyle(
            color: VirilColors.ice, fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: progress, minHeight: 7,
              backgroundColor: VirilColors.line, color: VirilColors.gold),
        ),
        const SizedBox(height: 5),
        Text('${xp % 300} / 300 XP до следующей лиги',
            style: const TextStyle(color: VirilColors.muted, fontSize: 9)),
      ]),
    );
  }

  Widget _sectionCard({required String title, required Widget child, Widget? trailing}) =>
      Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: VirilColors.stone,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: VirilColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: const TextStyle(
                color: VirilColors.gold, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w900))),
            if (trailing != null) trailing,
          ]),
          const SizedBox(height: 12),
          child,
        ]),
      );

  Widget _metric(String value, String label, IconData icon, Color color) =>
      Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: VirilColors.black.withValues(alpha: .38),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: VirilColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(height: 8),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: VirilColors.muted, fontSize: 8,
                  letterSpacing: .5, fontWeight: FontWeight.w800)),
        ]),
      );

  Widget _progressLine(String title, int value) => Row(children: [
    Expanded(child: Text(title, style: const TextStyle(color: VirilColors.muted, fontSize: 11))),
    Text('$value', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
  ]);
}
