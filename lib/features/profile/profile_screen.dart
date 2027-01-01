import 'package:flutter/material.dart';
import '../../core/widgets/viril_staggered_list.dart';
import '../../core/localization/viril_localizations.dart';
import '../../core/widgets/glass_card.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/viril_colors.dart';
import '../../core/data/viril_store.dart';
import 'data/profile_store.dart';
import 'global_league_screen.dart';
import 'widgets/league_emblem.dart';
import 'widgets/profile_avatar.dart';
import 'widgets/profile_frame.dart';
import 'data/global_league_data.dart';
import 'profile_settings_screen.dart';
import 'future_features_screen.dart';
import 'viril_store_screen.dart';
import '../community/community_screen.dart';
import '../auth/auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    ProfileStore.instance.initialize();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([VirilStore.instance, ProfileStore.instance]),
    builder: (context, _) {
      final stats = VirilStore.instance;
      final profile = ProfileStore.instance;
      final league = _leagueFor(stats.xp);
      return VirilStaggeredList(pageIndex: 4, 
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 118),
        children: [
          _profileCover(context, profile, stats, league),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _ProfileQuickAction(icon: Icons.chat_bubble_rounded, title: context.tr('Личные сообщения'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CommunityScreen(initialTab: 0))))),
            const SizedBox(width: 8),
            Expanded(child: _ProfileQuickAction(icon: Icons.emoji_events_rounded, title: context.tr('Глобальная лига'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GlobalLeagueScreen())))),
            const SizedBox(width: 8),
            Expanded(child: _ProfileQuickAction(icon: Icons.shopping_bag_rounded, title: context.tr('Магазин'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VirilStoreScreen())))),
            const SizedBox(width: 8),
            Expanded(child: _ProfileQuickAction(icon: Icons.sports_esports_rounded, title: context.tr('Мотивационная игра'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MotivationGameScreen())))),
          ]),
          const SizedBox(height: 12),
          _FutureProfileTile(
            icon: Icons.redeem_rounded, title: context.tr('Пригласить друга')+' +', accent: VirilColors.ice,
            compact: true,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InviteFriendScreen())),
          ),
          _ActionTile(
            icon: profile.isSignedIn ? Icons.verified_user_rounded : Icons.person_add_alt_1_rounded,
            compact: true,
            title: profile.isSignedIn ? context.tr('Аккаунт Viril успешно подключён.') : context.tr('Войти'),
            subtitle: '',
            onTap: () => profile.isSignedIn
                ? _manageAccount(context)
                : _openAuth(context),
          ),
          _ActionTile(compact: true, icon: Icons.quiz_outlined, title: context.tr('Ответы на вопросы'),
            subtitle: '', onTap: () => _openFaq(context)),
          _ActionTile(compact: true, icon: Icons.support_agent_rounded, title: context.tr('Поддержка'),
            subtitle: '', onTap: () => _openSupport(context)),
          _ActionTile(compact: true, icon: Icons.send_rounded, title: context.tr('Менеджер'),
            subtitle: '', onTap: () => _openTelegram(context)),
          _ActionTile(compact: true, 
            icon: Icons.shield_outlined,
            title: context.tr('Конфиденциальность'),
            subtitle: '',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const _PrivacyCenterScreen()),
            ),
          ),
          _ActionTile(compact: true, 
            icon: Icons.info_outline_rounded,
            title: context.tr('О приложении'),
            subtitle: '',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const _AboutVirilScreen()),
            ),
          ),
          const SizedBox(height: 16),
          Center(child: Text(context.tr('VIRIL · ПУТЬ СОЗДАЁШЬ ТЫ'), style: TextStyle(
            color: VirilColors.gold.withValues(alpha: .55), fontSize: 9, letterSpacing: 2.1, fontWeight: FontWeight.w800))),
        ],
      );
    },
  );

  Widget _profileCover(BuildContext context, ProfileStore profile, VirilStore stats, _League league) {
    return CustomPaint(
      foregroundPainter: _ProfileMaskPainter(25),
      child: Container(
      height: 270,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 20, offset: Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        Image.asset('assets/profile_cover/profile-cover.jpg', fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF626870), Color(0xFF242830), Color(0xFF08090C)])))),
        Positioned(right: 12, top: 10, child: IconButton(
          tooltip: context.tr('Настройки профиля'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileSettingsScreen())),
          style: IconButton.styleFrom(backgroundColor: Colors.black.withValues(alpha: .35),
            side: BorderSide(color: VirilColors.gold.withValues(alpha: .45))),
          icon: const Icon(Icons.settings_rounded, color: VirilColors.gold))),
        Positioned(left: 15, right: 12, top: 62, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              ProfileAvatar(profile: profile, size: 68, iconSize: 30),
              const SizedBox(width: 12),

              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(profile.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 4),
                Text('${context.tr('УРОВЕНЬ')} ${stats.level}  ·  ${league.name.toUpperCase()}',
                  style: const TextStyle(fontSize: 9, letterSpacing: 1.15, color: VirilColors.gold, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text('ID: ${profile.userId.isEmpty ? 'создаётся…' : profile.userId}',
                  style: const TextStyle(fontSize: 9, letterSpacing: .8, color: Colors.white70, fontWeight: FontWeight.w600)),
              ])),
              IconButton(
                tooltip: context.tr('Изменить никнейм, цитату и аватар'),
                onPressed: _editProfile,
                style: IconButton.styleFrom(backgroundColor: Colors.black.withValues(alpha: .36),
                  side: BorderSide(color: VirilColors.ice.withValues(alpha: .5))),
                icon: const Icon(Icons.edit_rounded, color: VirilColors.ice, size: 19),
              ),
            ]),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .32),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: Colors.white.withValues(alpha: .15)),
              ),
              child: Text(profile.bio.isEmpty ? context.tr('Добавь свою личную цитату…') : '«${profile.bio}»',
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 11, height: 1.35, fontStyle: FontStyle.italic)),
            ),
            const SizedBox(height: 9),
            _lifetimeStats(stats),
          ],
        )),
      ]),
      ),
    );
  }

  Widget _lifetimeStats(VirilStore stats) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .48),
      borderRadius: BorderRadius.circular(15), border: Border.all(color: VirilColors.gold.withValues(alpha: .25))),
    child: Row(children: [
      _StatItem(icon: Icons.local_fire_department_rounded, value: '${stats.activeDaysStreak}', label: context.tr('АКТИВ')),
      _statDivider(),
      _StatItem(icon: Icons.bolt_rounded, value: '${stats.xp}', label: context.tr('ОБЩИЙ XP')),
      _statDivider(),
      _StatItem(icon: Icons.task_alt_rounded, value: '${stats.completedCount}', label: context.tr('ЗАДАЧ')),
      _statDivider(),
      _StatItem(icon: Icons.military_tech_rounded, value: '${stats.level}', label: context.tr('УРОВЕНЬ')),
    ]),
  );

  Widget _statDivider() => Container(width: 1, height: 32, color: Colors.white24);

  Widget _leagueCard(BuildContext context, VirilStore stats, _League league) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GlobalLeagueScreen())),
    child: CustomPaint(
      foregroundPainter: _ProfileMaskPainter(18),
      child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 7))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
          Positioned.fill(child: Image.asset(
            'assets/section_cards/global_league/global-league.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF303640), Color(0xFF11161E)]),
              ),
            ),
          )),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(context.tr('ГЛОБАЛЬНАЯ ЛИГА'), style: TextStyle(color: VirilColors.gold, fontSize: 11,
            letterSpacing: 1.7, fontWeight: FontWeight.w900))),
          const Icon(Icons.open_in_new_rounded, color: VirilColors.gold, size: 16),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          LeagueEmblem(
            number: league.number,
            materialName: league.name,
            size: 40,
            unlocked: true,
            active: true,
          ),
          const SizedBox(width: 9),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(league.name, style: TextStyle(color: league.color, fontSize: 17, fontWeight: FontWeight.w900)),
            Text(league.description, style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
          ])),
          Text(context.tr('СЕЗОН'), style: TextStyle(color: VirilColors.muted, fontSize: 9, letterSpacing: 1.1)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _LeagueValue(label: context.tr('МЕСТО В ЛИГЕ'), value: '—'),
          const SizedBox(width: 20),
          _LeagueValue(label: context.tr('ТЕКУЩИЙ СЕЗОН'), value: '${stats.xp} XP'),
          const SizedBox(width: 20),
          _LeagueValue(label: context.tr('ПРОШЛЫЙ СЕЗОН'), value: '—'),
        ]),

        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text(context.tr('ОТКРЫТЬ ЛИГУ'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900)),
          SizedBox(width: 5), Icon(Icons.arrow_forward_rounded, color: VirilColors.gold, size: 15),
        ]),
            ]),
          ),
        ]),
      ),
      ),
    ),
  );

  Widget _sectionLabel(String text) => Text(text, style: const TextStyle(
    color: VirilColors.gold, fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w900));

  Future<void> _editProfile() async {
    final profile = ProfileStore.instance;
    final nameController = TextEditingController(text: profile.name);
    final quoteController = TextEditingController(text: profile.bio);
    var avatar = profile.avatarIndex;
    var frame = profile.frameIndex;
    const avatarIcons = <IconData>[
      Icons.psychology_rounded, Icons.auto_awesome_rounded, Icons.fitness_center_rounded,
      Icons.self_improvement_rounded, Icons.menu_book_rounded, Icons.school_rounded,
      Icons.lightbulb_rounded, Icons.explore_rounded, Icons.shield_rounded,
      Icons.bolt_rounded, Icons.favorite_rounded, Icons.spa_rounded,
      Icons.track_changes_rounded, Icons.military_tech_rounded, Icons.waves_rounded,
      Icons.rocket_launch_rounded, Icons.nights_stay_rounded, Icons.public_rounded,
      Icons.diamond_rounded, Icons.emoji_events_rounded,
    ];

    Future<int?> chooseAvatar(int current) => showDialog<int>(
      context: context,
      builder: (pickerContext) => AlertDialog(
        backgroundColor: VirilColors.stone,
        title: Text(context.tr('Изменить аватарку')),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            itemCount: avatarIcons.length + 1,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4, mainAxisSpacing: 9, crossAxisSpacing: 9,
            ),
            itemBuilder: (_, index) {
              final value = index - 1;
              final selected = current == value;
              return InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => Navigator.pop(pickerContext, value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(
                    color: selected ? VirilColors.gold.withValues(alpha: .2) : VirilColors.stoneLight,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: selected ? VirilColors.gold : VirilColors.line,
                      width: selected ? 1.6 : 1,
                    ),
                  ),
                  child: Icon(
                    index == 0 ? Icons.person_off_rounded : avatarIcons[index - 1],
                    color: selected ? VirilColors.gold : VirilColors.muted,
                    size: 25,
                  ),
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(pickerContext), child: Text(context.tr('Закрыть')))],
      ),
    );

    Future<int?> chooseFrame(int current) => showDialog<int>(
      context: context,
      builder: (pickerContext) => AlertDialog(
        backgroundColor: VirilColors.stone,
        title: Text(context.tr('Рамка профиля')),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            itemCount: ProfileFrame.styles.length + 1,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, mainAxisSpacing: 9, crossAxisSpacing: 9, childAspectRatio: 2.55,
            ),
            itemBuilder: (_, index) {
              final value = index - 1;
              final selected = current == value;
              return InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => Navigator.pop(pickerContext, value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                  decoration: BoxDecoration(
                    color: selected ? VirilColors.gold.withValues(alpha: .12) : VirilColors.stoneLight,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: selected ? VirilColors.gold : VirilColors.line,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(children: [
                    if (index == 0)
                      const SizedBox(
                        width: 32, height: 32,
                        child: Icon(Icons.circle_outlined, color: VirilColors.muted, size: 23),
                      )
                    else
                      ProfileFrame(
                        frameIndex: index - 1, size: 32,
                        child: const Icon(Icons.auto_awesome_rounded, size: 15, color: Colors.white),
                      ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        index == 0 ? 'Без рамки' : ProfileFrame.styles[index - 1].name,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10, fontWeight: FontWeight.w800,
                          color: selected ? VirilColors.gold : VirilColors.text,
                        ),
                      ),
                    ),
                    if (selected) const Icon(Icons.check_circle_rounded, color: VirilColors.gold, size: 14),
                  ]),
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(pickerContext), child: Text(context.tr('Закрыть')))],
      ),
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Widget selectionTile({
            required String title,
            required String value,
            required IconData icon,
            required VoidCallback onTap,
          }) => Material(
            color: VirilColors.stoneLight.withValues(alpha: .8),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                child: Row(children: [
                  Icon(icon, color: VirilColors.ice, size: 19),
                  const SizedBox(width: 9),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr(title), style: const TextStyle(
                        color: VirilColors.text, fontSize: 11, fontWeight: FontWeight.w800,
                      )),
                      const SizedBox(height: 2),
                      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: VirilColors.muted, fontSize: 9)),
                    ],
                  )),
                  const Icon(Icons.chevron_right_rounded, color: VirilColors.muted, size: 19),
                ]),
              ),
            ),
          );

          return AlertDialog(
            backgroundColor: VirilColors.stone,
            title: Text(context.tr('Мой профиль')),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(context.tr('НИКНЕЙМ'), style: TextStyle(
                      color: VirilColors.gold, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900,
                    )),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameController, maxLength: 24,
                      decoration: const InputDecoration(hintText: 'Твой никнейм'),
                    ),
                    const SizedBox(height: 10),
                    Text(context.tr('ЛИЧНАЯ ЦИТАТА'), style: TextStyle(
                      color: VirilColors.gold, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900,
                    )),
                    const SizedBox(height: 6),
                    TextField(
                      controller: quoteController, maxLength: 110, maxLines: 2,
                      decoration: const InputDecoration(hintText: 'Фраза, которая отражает твой путь'),
                    ),
                    const SizedBox(height: 12),
                    selectionTile(
                      title: 'Изменить аватарку',
                      value: avatar < 0 ? 'Без аватарки' : 'Выбрана аватарка ' + (avatar + 1).toString() + ' из ' + avatarIcons.length.toString(),
                      icon: Icons.account_circle_rounded,
                      onTap: () async {
                        final selected = await chooseAvatar(avatar);
                        if (selected != null) setDialogState(() => avatar = selected);
                      },
                    ),
                    const SizedBox(height: 8),
                    selectionTile(
                      title: 'Рамка профиля',
                      value: frame < 0 ? 'Без рамки' : ProfileFrame.styles[frame].name,
                      icon: Icons.crop_free_rounded,
                      onTap: () async {
                        final selected = await chooseFrame(frame);
                        if (selected != null) setDialogState(() => frame = selected);
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('Отмена'))),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.tr('Сохранить'))),
            ],
          );
        },
      ),
    );

    if (result == true) {
      final nickname = nameController.text.trim().replaceAll('@', '').toLowerCase();
      const demoNicknames = <String>{
        'artem', 'artem_01', 'maksim', 'maksim.fit', 'daniil', 'dan_vision',
        'timur', 'timur.focus', 'eldar', 'eldar_move', 'alex', 'alex.mind',
      };
      if (nickname.isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('Никнейм не может быть пустым.'))),
        );
      } else if (demoNicknames.contains(nickname)) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('Этот никнейм уже занят. Выбери другой.'))),
        );
      } else {
        await profile.updateProfile(
          name: nameController.text, bio: quoteController.text,
          avatarIndex: avatar, frameIndex: frame,
        );
      }
    }
    nameController.dispose();
    quoteController.dispose();
  }

  Future<void> _openFaq(BuildContext context) async => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _FaqScreen()));
  Future<void> _openAuth(BuildContext context) async {
    final connected = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
    if (connected == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Аккаунт Viril успешно подключён.'))),
      );
    }
  }

  Future<void> _manageAccount(BuildContext context) async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VirilColors.stone,
        title: Text(context.tr('Аккаунт Viril')),
        content: Text(
          'Подключённый аккаунт: ${ProfileStore.instance.accountEmail}\nID: ${ProfileStore.instance.userId}\n\nВыйти, чтобы подключить другой аккаунт?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('Отмена')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.tr('Выйти')),
          ),
        ],
      ),
    );
    if (shouldSignOut != true) return;
    try {
      await ProfileStore.instance.signOut();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('Вы вышли из аккаунта.'))),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('Не удалось выйти. Проверь интернет и повтори попытку.'))),
        );
      }
    }
  }
  Future<void> _openSupport(BuildContext context) async {
    final uri = Uri(scheme: 'mailto', path: 'VirilSupport@gmail.com',
      queryParameters: {'subject': 'Поддержка Viril'});
    await launchExternal(context, uri);
  }
  Future<void> _openTelegram(BuildContext context) async =>
      launchExternal(context, Uri.parse('https://t.me/Virilgo'));

  static _League _leagueFor(int xp) {
    final index = GlobalLeagueData.leagueIndexForXp(xp);
    final name = GlobalLeagueData.allLeagues[index];
    return _League(name, 'Лига ${index + 1} из 60 · уровень ${GlobalLeagueData.levelForXp(xp)}', GlobalLeagueData.colorForLeague(index), index + 1);
  }
}

Future<void> launchExternal(BuildContext context, Uri uri) async {
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('Не удалось открыть приложение. Проверь, установлено ли нужное приложение.'))));
  }
}

class _League { const _League(this.name, this.description, this.color, this.number); final String name, description; final Color color; final int number; }
class _StatItem extends StatelessWidget {
  const _StatItem({required this.icon, required this.value, required this.label});
  final IconData icon; final String value, label;
  @override Widget build(BuildContext context) => Expanded(child: Column(children: [
    Icon(icon, size: 17, color: VirilColors.gold), const SizedBox(height: 5),
    Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
    const SizedBox(height: 3), Text(label, style: const TextStyle(fontSize: 7, color: VirilColors.muted, letterSpacing: .7, fontWeight: FontWeight.w800)),
  ]));
}
class _LeagueValue extends StatelessWidget {
  const _LeagueValue({required this.label, required this.value});
  final String label, value;
  @override Widget build(BuildContext context) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: VirilColors.muted, fontSize: 7, letterSpacing: .6)),
    const SizedBox(height: 4), Text(value, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
  ]));
}
class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.title, required this.subtitle, required this.onTap, this.compact = false});
  final bool compact;
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Material(color: Colors.transparent, borderRadius: BorderRadius.circular(17),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(17),
        child: compact ? _ProfilePlainTile(
          icon: icon, title: title,
        ) : GlassCard(radius: 17, padding: EdgeInsets.zero,
          child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
            leading: Icon(icon, color: VirilColors.gold, size: 23),
            title: Text(context.tr(title), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            subtitle: Text(context.tr(subtitle), style: const TextStyle(fontSize: 10, color: VirilColors.muted)),
            trailing: const Icon(Icons.chevron_right_rounded, color: VirilColors.muted)),
        ),
      ),
    ),
  );
}

class _FaqScreen extends StatelessWidget {
  const _FaqScreen();
  static const _items = <(String, String)>[
    ('Что такое Viril?', 'Viril — приложение для комплексного саморазвития. Оно помогает организовывать задачи, привычки и личные цели.'),
    ('Как начисляется XP?', 'Опыт начисляется за выполнение задач и доступные действия в разделах приложения. Значения отображаются в твоём локальном профиле.'),
    ('Что такое активные дни?', 'Это количество календарных дней, в которые приложение зафиксировало активность.'),
    ('Как работает уровень?', 'Уровень рассчитывается на основе накопленного XP. Сейчас расчёт выполняется на устройстве.'),
    ('Как работает Глобальная лига?', 'Экран лиги подготовлен, но мировой рейтинг появится после подключения регистрации, сервера и синхронизации результатов.'),
    ('Можно ли пользоваться без регистрации?', 'Да. Сейчас профиль и прогресс доступны локально без Google-аккаунта.'),
    ('Как изменить никнейм?', 'Открой профиль и нажми «Изменить никнейм» под именем.'),
    ('Как поменять язык?', 'Открой настройки профиля и выбери раздел «Язык». Сохранённый язык будет использоваться как предпочтение приложения; полная локализация экранов подключается поэтапно.'),
    ('Как сбросить прогресс?', 'В настройках профиля выбери «Сброс прогресса». Приложение попросит подтвердить действие перед удалением локальных результатов.'),
    ('Как связаться с поддержкой?', 'Используй кнопку «Поддержка» в профиле или напиши на VirilSupport@gmail.com.'),
    ('Где получить помощь в Telegram?', 'Нажми «Менеджер TG» в профиле, чтобы открыть контакт @Virilgo.'),
  ];
  @override Widget build(BuildContext context) => Scaffold(
    
    appBar: AppBar(title: Text(context.tr("Ответы на вопросы")), ),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Text(context.tr('ПОМОЩЬ VIRIL'), style: TextStyle(color: VirilColors.gold, letterSpacing: 2, fontWeight: FontWeight.w900)),
      const SizedBox(height: 14),
      for (final item in _items) Card(color: VirilColors.stone, child: ExpansionTile(
        iconColor: VirilColors.gold, collapsedIconColor: VirilColors.muted,
        title: Text(item.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [Align(alignment: Alignment.centerLeft, child: Text(item.$2,
          style: const TextStyle(color: VirilColors.muted, height: 1.5, fontSize: 12)))],
      )),
    ]),
  );
}



class _LegalDocument {
  const _LegalDocument({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.sections,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<(String, String)> sections;
}

const _legalDocuments = <_LegalDocument>[
  _LegalDocument(
    title: 'Политика конфиденциальности',
    subtitle: 'Какие данные могут обрабатываться и как ими управлять',
    icon: Icons.privacy_tip_outlined,
    sections: [
      ('Какие данные', 'В зависимости от используемых функций Viril может обрабатывать данные аккаунта (например, имя и email), никнейм и идентификатор профиля, аватар, цели, привычки и прогресс, а также сообщения и другой контент, который пользователь отправляет через приложение. Технические сведения могут включать данные об устройстве, версии приложения и диагностические журналы.'),
      ('Для чего используются данные', 'Данные нужны для входа в аккаунт, отображения профиля, синхронизации прогресса, работы личных сообщений, защиты сервиса, поддержки пользователей и предоставления функций Viril AI. Необходимость каждого вида данных должна соответствовать конкретной функции.'),
      ('Сторонние поставщики', 'Для отдельных функций могут использоваться Google (вход через Google), Supabase (аккаунты и связанные данные) и Cloudflare (инфраструктура AI, если эта функция включена). Перед публикацией этой политики владелец Viril должен проверить фактическую конфигурацию, перечень получателей данных, регионы обработки и актуальные договоры с поставщиками.'),
      ('Хранение и передача', 'Данные могут обрабатываться в странах, отличных от страны пользователя. Применимые меры защиты и основания международной передачи должны быть определены с учётом законодательства страны пользователя. Сроки хранения должны быть ограничены целью обработки и раскрыты в окончательной опубликованной версии политики.'),
      ('Права пользователя', 'В зависимости от применимого законодательства пользователь может иметь право запросить доступ к своим данным, исправление, удаление, ограничение обработки, переносимость данных или отозвать согласие. Для обращений используйте VirilSupport@gmail.com.'),
      ('Безопасность и обновления', 'Viril должен применять разумные технические и организационные меры защиты, ограничивать доступ к данным и своевременно исправлять выявленные уязвимости. Политика обновляется при существенных изменениях функций или способов обработки данных.'),
      ('Важно перед публикацией', 'Этот текст является базовым описанием, а не подтверждением фактической настройки серверов. До публичного запуска необходимо сверить его с реальными таблицами Supabase, настройками Google OAuth, AI-запросами, журналами, сроками хранения и всеми используемыми SDK.'),
    ],
  ),
  _LegalDocument(
    title: 'Пользовательское соглашение',
    subtitle: 'Основные условия использования приложения',
    icon: Icons.description_outlined,
    sections: [
      ('Принятие условий', 'Используя Viril, пользователь подтверждает, что ознакомился с условиями и соблюдает их. Если пользователь не согласен с условиями, ему следует прекратить использование приложения.'),
      ('Возраст', 'Viril предназначен для пользователей от 16 лет. Возрастные требования и необходимость согласия родителя или опекуна могут отличаться в зависимости от страны. Доступ должен предоставляться только с учётом применимых местных требований.'),
      ('Правила использования', 'Запрещено использовать Viril для мошенничества, спама, преследования, угроз, нарушения прав других лиц, вмешательства в работу сервиса или попыток получить несанкционированный доступ к аккаунтам и данным.'),
      ('Доступность сервиса', 'Функции могут изменяться, временно становиться недоступными или прекращаться по техническим, правовым или безопасностным причинам. Существенные изменения условий следует сообщать пользователям понятным способом.'),
      ('Ответственность', 'Ничто в соглашении не ограничивает права пользователя или ответственность Viril в той мере, в которой такое ограничение запрещено применимым законом. Окончательные условия и применимое право должны быть проверены юристом для рынков распространения приложения.'),
    ],
  ),
  _LegalDocument(
    title: 'Правила использования Viril AI',
    subtitle: 'Ограничения и особенности AI-помощника',
    icon: Icons.auto_awesome_outlined,
    sections: [
      ('Возможны ошибки', 'Ответы AI могут быть неполными, неточными или устаревшими. Проверяйте важную информацию по надёжным источникам и не принимайте автоматические ответы за гарантированно верные.'),
      ('Не профессиональная консультация', 'Viril AI не заменяет врача, юриста, финансового или другого квалифицированного специалиста и не предоставляет профессиональную консультацию.'),
      ('Личные данные', 'Не отправляйте AI пароли, платёжные реквизиты, документы, точные адреса или другие сведения, раскрытие которых может причинить вред. Перед отправкой запроса учитывайте, что он может обрабатываться поставщиком AI для формирования ответа.'),
      ('Ответственность пользователя', 'Пользователь самостоятельно оценивает ответы и решает, применять ли предложенные идеи. Не используйте AI для незаконных действий, нарушения прав других лиц или причинения вреда.'),
    ],
  ),
  _LegalDocument(
    title: 'Правила сообщества',
    subtitle: 'Безопасное общение и взаимодействие пользователей',
    icon: Icons.groups_2_outlined,
    sections: [
      ('Уважительное общение', 'Запрещены угрозы, травля, преследование, дискриминационные оскорбления, публикация чужих личных данных без разрешения и нежелательный спам.'),
      ('Жалобы и блокировка', 'Пользователям рекомендуется прекращать нежелательное общение с помощью доступных средств блокировки и сообщать о нарушениях в поддержку Viril. Каналы жалоб и порядок рассмотрения должны быть доступны и понятны.'),
      ('Меры при нарушениях', 'При нарушении правил Viril может ограничить отдельные функции или доступ к аккаунту в соответствии с применимым законом и прозрачной процедурой рассмотрения обращений.'),
    ],
  ),
  _LegalDocument(
    title: 'Правила использования V-Coin',
    subtitle: 'Условия виртуальных баллов и внутриигровых функций',
    icon: Icons.toll_outlined,
    sections: [
      ('Виртуальные единицы', 'V-Coin предназначены для использования только внутри Viril в функциях, которые прямо поддерживают эту валюту. Если иное не будет отдельно объявлено и разрешено законом, V-Coin не являются банковским счётом, электронными деньгами или обещанием денежной выплаты.'),
      ('Ограничения', 'Нельзя пытаться обманным способом получать, изменять или передавать V-Coin. Возможности обмена, передачи, возврата и использования определяются описанием конкретной функции и применимым законодательством.'),
      ('Изменения', 'Правила начисления и использования V-Coin могут изменяться. Существенные изменения должны быть сообщены пользователям до их применения, когда этого требует закон.'),
    ],
  ),
  _LegalDocument(
    title: 'Удаление аккаунта и данных',
    subtitle: 'Как запросить удаление и что происходит после него',
    icon: Icons.person_remove_outlined,
    sections: [
      ('Запрос на удаление', 'Пользователь может обратиться через доступную функцию приложения или написать на VirilSupport@gmail.com с запросом на удаление аккаунта и связанных персональных данных. Для Google Play также потребуется доступная внешняя веб-страница подачи такого запроса.'),
      ('Что удаляется', 'После подтверждения запроса должны быть удалены аккаунт и связанные данные, которые больше не требуется хранить: профиль, пользовательский контент, прогресс и связанные записи у используемых поставщиков, насколько это технически и юридически применимо.'),
      ('Ограниченное хранение', 'Отдельные сведения могут сохраняться только тогда, когда это необходимо и разрешено законом, например для безопасности, предотвращения мошенничества или исполнения юридических обязанностей. Причины и сроки такого хранения должны быть раскрыты пользователю.'),
      ('Статус функции', 'Наличие этого информационного раздела само по себе не означает, что автоматическое удаление уже реализовано. Перед публикацией необходимо подключить и проверить полный процесс удаления в приложении, на сервере и у поставщиков данных.'),
    ],
  ),
  _LegalDocument(
    title: 'Авторские права',
    subtitle: 'Права на материалы и пользовательский контент',
    icon: Icons.copyright_outlined,
    sections: [
      ('Материалы Viril', 'Название, логотип, интерфейс, графика, тексты и другие материалы Viril охраняются применимыми нормами об интеллектуальной собственности. Их использование вне разрешённых способов требует согласия правообладателя.'),
      ('Контент пользователей', 'Пользователь сохраняет права на созданный им контент и отвечает за наличие необходимых прав и разрешений на его публикацию. Отправляя контент в функции приложения, пользователь предоставляет только те разрешения на его обработку и отображение, которые необходимы для работы выбранной функции.'),
      ('Жалобы на нарушение прав', 'Сообщения о предполагаемом нарушении авторских прав можно направлять на VirilSupport@gmail.com с описанием материала и подтверждением полномочий заявителя.'),
    ],
  ),
  _LegalDocument(
    title: 'Юридические обращения',
    subtitle: 'Связь по вопросам данных, прав и соблюдения правил',
    icon: Icons.mail_outline_rounded,
    sections: [
      ('Контакт', 'По вопросам конфиденциальности, удаления данных, пользовательских прав и юридических уведомлений можно написать на VirilSupport@gmail.com.'),
      ('Что указать', 'Опишите запрос, укажите способ безопасной обратной связи и приложите только те сведения, которые необходимы для его рассмотрения. Не отправляйте пароли или платёжные данные.'),
      ('Сроки ответа', 'Обращения рассматриваются в сроки, предусмотренные применимым законодательством. Для отдельных запросов может потребоваться подтверждение того, что обращается владелец аккаунта.'),
    ],
  ),
];

class _PrivacyCenterScreen extends StatelessWidget {
  const _PrivacyCenterScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Конфиденциальность'))),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        const Text(
          'ПРАВИЛА И ДОКУМЕНТЫ VIRIL',
          style: TextStyle(color: VirilColors.gold, fontSize: 10, letterSpacing: 1.7, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        const Text(
          'Здесь собраны сведения о данных, правилах и условиях использования приложения.',
          style: TextStyle(color: VirilColors.muted, fontSize: 12, height: 1.5),
        ),
        const SizedBox(height: 14),
        for (final document in _legalDocuments)
          Container(
            margin: const EdgeInsets.only(bottom: 9),
            decoration: BoxDecoration(
              color: VirilColors.stone,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: VirilColors.line),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              leading: Icon(document.icon, color: VirilColors.ice, size: 23),
              title: Text(context.tr(document.title), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(context.tr(document.subtitle), style: const TextStyle(fontSize: 10, color: VirilColors.muted, height: 1.35)),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, color: VirilColors.muted),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => _LegalDocumentScreen(document: document)),
              ),
            ),
          ),
        const SizedBox(height: 8),
        const Text(
          'Юридические тексты необходимо сверить с фактической работой приложения и требованиями стран, где доступен Viril.',
          style: TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.45),
        ),
      ],
    ),
  );
}

class _LegalDocumentScreen extends StatelessWidget {
  const _LegalDocumentScreen({required this.document});
  final _LegalDocument document;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr(document.title), maxLines: 1, overflow: TextOverflow.ellipsis)),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
      children: [
        Text(context.tr(document.subtitle), style: const TextStyle(color: VirilColors.muted, fontSize: 12, height: 1.45)),
        const SizedBox(height: 16),
        for (final section in document.sections)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: VirilColors.stone,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: VirilColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(section.$1, style: const TextStyle(color: VirilColors.text, fontSize: 13, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(section.$2, style: const TextStyle(color: VirilColors.muted, fontSize: 12, height: 1.55)),
              ],
            ),
          ),
      ],
    ),
  );
}

class _AboutVirilScreen extends StatelessWidget {
  const _AboutVirilScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('О приложении'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 18),
        const Center(
          child: Text('VIRIL', style: TextStyle(color: VirilColors.text, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 5)),
        ),
        const SizedBox(height: 8),
        const Center(
          child: Text('ПУТЬ СОЗДАЁШЬ ТЫ', style: TextStyle(color: VirilColors.gold, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 2)),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(color: VirilColors.stone, borderRadius: BorderRadius.circular(18), border: Border.all(color: VirilColors.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('О VIRIL'), style: TextStyle(color: VirilColors.gold, fontSize: 10, letterSpacing: 1.6, fontWeight: FontWeight.w900)),
            SizedBox(height: 9),
            Text(
              'Viril — приложение для комплексного саморазвития. Оно помогает ставить личные цели, формировать привычки, отслеживать прогресс, получать полезные материалы и использовать инструменты для физического, интеллектуального и личностного роста.',
              style: TextStyle(color: VirilColors.text, fontSize: 13, height: 1.55),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        _aboutRow(context, Icons.people_alt_outlined, 'Возрастное назначение', '16+'),
        _aboutRow(context, Icons.public_rounded, 'Доступность', 'Международная аудитория'),
        _aboutRow(context, Icons.auto_awesome_outlined, 'AI-помощник', 'Инструмент поддержки и планирования'),
        _aboutRow(context, Icons.mail_outline_rounded, 'Поддержка', 'VirilSupport@gmail.com'),
        const SizedBox(height: 18),
        const Center(child: Text('VIRIL · ПУТЬ СОЗДАЁШЬ ТЫ', style: TextStyle(color: VirilColors.muted, fontSize: 9, letterSpacing: 1.5))),
      ],
    ),
  );

  Widget _aboutRow(BuildContext context, IconData icon, String title, String value) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    decoration: BoxDecoration(color: VirilColors.stone, borderRadius: BorderRadius.circular(14), border: Border.all(color: VirilColors.line)),
    child: Row(children: [
      Icon(icon, color: VirilColors.ice, size: 20),
      const SizedBox(width: 11),
      Expanded(child: Text(context.tr(title), style: const TextStyle(fontSize: 11, color: VirilColors.muted))),
      const SizedBox(width: 8),
      Flexible(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
    ]),
  );
}

/// Top rim and upper side edges fade out smoothly toward the middle of each card.
class _ProfileMaskPainter extends CustomPainter {
  const _ProfileMaskPainter(this.radius);
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(.65), Radius.circular(radius)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0, .16, .34, .52, .72, 1],
        colors: [
          Color(0x9AA6B3C1),
          Color(0x687D8998),
          Color(0x354B5664),
          Color(0x123D4855),
          Color(0x043D4855),
          Color(0x003D4855),
        ],
      ).createShader(rect);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ProfileMaskPainter oldDelegate) => oldDelegate.radius != radius;
}


class _ProfilePlainTile extends StatelessWidget {
  const _ProfilePlainTile({required this.icon, required this.title, this.subtitle, this.iconColor = VirilColors.gold});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: VirilColors.stoneLight.withValues(alpha: .28),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: VirilColors.line),
    ),
    child: Row(children: [
      Icon(icon, color: iconColor, size: 22),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(context.tr(title), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(context.tr(subtitle!), style: const TextStyle(fontSize: 10, color: VirilColors.muted)),
        ],
      ])),
    ]),
  );
}

class _FutureProfileTile extends StatelessWidget {
  const _FutureProfileTile({required this.icon, required this.title, required this.accent, required this.onTap, this.compact = false});
  final IconData icon;
  final String title;
  final Color accent;
  final VoidCallback onTap;
  final bool compact;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Material(color: Colors.transparent, borderRadius: BorderRadius.circular(14),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14),
        child: _ProfilePlainTile(icon: icon, title: title, iconColor: accent),
      ),
    ),
  );
}

class _ProfileQuickAction extends StatelessWidget {
  const _ProfileQuickAction({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    label: title, button: true,
    child: Tooltip(message: title, child: AspectRatio(
      aspectRatio: 1,
      child: Material(color: Colors.transparent, borderRadius: BorderRadius.circular(16),
        child: InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap,
          child: GlassCard(radius: 16, padding: EdgeInsets.zero,
            child: Center(child: Icon(icon, color: VirilColors.gold, size: 27)))),
      ),
    )),
  );
}
