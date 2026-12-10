import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/services/referral_service.dart';
import '../../core/theme/viril_colors.dart';
import 'data/profile_store.dart';
import '../../core/widgets/glass_card.dart';

class MotivationGameScreen extends StatelessWidget {
  const MotivationGameScreen({super.key});
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: VirilColors.voidBlack,
    appBar: AppBar(title: const Text('Мотивационная игра'), backgroundColor: Colors.transparent),
    body: ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 30), children: [
      GlassCard(child: Column(children: [
        Container(width: 78, height: 78, decoration: BoxDecoration(shape: BoxShape.circle,
          color: VirilColors.gold.withValues(alpha: .12), border: Border.all(color: VirilColors.gold.withValues(alpha: .4))),
          child: const Icon(Icons.emoji_events_rounded, color: VirilColors.gold, size: 38)),
        const SizedBox(height: 14),
        const Text('ТВОЙ ПРОГРЕСС МОЖЕТ СТАТЬ ВОЗНАГРАЖДЕНИЕМ',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, height: 1.4)),
        const SizedBox(height: 9),
        const Text('Мы рассматриваем запуск мотивационной системы, в которой участники смогут выполнять полезные задания, развивать навыки и получать дополнительные поощрения.',
          textAlign: TextAlign.center, style: TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5)),
      ])),
      const SizedBox(height: 14),
      GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('МОЙ БАЛАНС', style: TextStyle(color: VirilColors.gold, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        const Text('— — —', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
        const Text('Баланс станет доступен после официального запуска программы.',
          style: TextStyle(color: VirilColors.muted, fontSize: 10)),
      ])),
      const SizedBox(height: 14),
      GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
        Text('БУДУЩИЕ ЗАДАНИЯ', style: TextStyle(color: VirilColors.gold, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
        SizedBox(height: 12),
        _FutureTask(icon: Icons.menu_book_rounded, title: 'Обучение', subtitle: 'Развивай знания и осваивай новое'),
        _FutureTask(icon: Icons.flag_rounded, title: 'Личные цели', subtitle: 'Выполняй запланированные этапы'),
        _FutureTask(icon: Icons.fitness_center_rounded, title: 'Полезные привычки', subtitle: 'Поддерживай регулярность и дисциплину'),
      ])),
      const SizedBox(height: 14),
      Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(
        color: VirilColors.gold.withValues(alpha: .08), borderRadius: BorderRadius.circular(17),
        border: Border.all(color: VirilColors.gold.withValues(alpha: .3))),
        child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, color: VirilColors.gold, size: 20),
          SizedBox(width: 10),
          Expanded(child: Text('Функция находится на стадии рассмотрения. Её запуск будет зависеть от развития проекта и появления устойчивой системы финансирования. Сейчас задания, баланс и денежные вознаграждения не активны. Мы не обещаем выплаты до официального объявления условий.',
            style: TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.5))),
        ]),
      ),
    ]),
  );
}

class InviteFriendScreen extends StatefulWidget {
  const InviteFriendScreen({super.key});

  @override
  State<InviteFriendScreen> createState() => _InviteFriendScreenState();
}

class _InviteFriendScreenState extends State<InviteFriendScreen> {
  @override
  void initState() {
    super.initState();
    ProfileStore.instance.initialize();
  }

  String _inviteLink(String code) =>
      Uri.https('viril-up.github.io', '/Viril-top/', {'ref': code}).toString();

  Future<void> _copyLink(String link) async {
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Пригласительная ссылка скопирована')),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: ProfileStore.instance,
    builder: (context, _) {
      final profile = ProfileStore.instance;
      final code = profile.isSignedIn ? profile.userId : '';
      final link = code.length == 4 ? _inviteLink(code) : '';

      return Scaffold(
        backgroundColor: VirilColors.voidBlack,
        appBar: AppBar(
          title: const Text('Пригласить друга'),
          backgroundColor: Colors.transparent,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
          children: [
            GlassCard(
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      gradient: LinearGradient(colors: [
                        VirilColors.gold.withValues(alpha: .24),
                        VirilColors.lava.withValues(alpha: .12),
                      ]),
                      border: Border.all(color: VirilColors.gold.withValues(alpha: .4)),
                    ),
                    child: const Icon(Icons.card_giftcard_rounded,
                        color: VirilColors.gold, size: 43),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ПРИГЛАШАЙ ДРУЗЕЙ · ПОЛУЧАЙ V-COIN',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: .5),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Поделись персональной ссылкой. Когда новый пользователь перейдёт по ней и успешно зарегистрируется, вы оба получите по 1 V-Coin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: VirilColors.muted, fontSize: 12, height: 1.55),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                    decoration: BoxDecoration(
                      color: VirilColors.stoneLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: VirilColors.line),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: const [
                        _ReferralReward(label: 'ТЕБЕ', amount: '+1'),
                        _ReferralReward(label: 'ДРУГУ', amount: '+1'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (link.isNotEmpty) ...[
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('ТВОЯ ПЕРСОНАЛЬНАЯ ССЫЛКА',
                        style: TextStyle(color: VirilColors.gold, fontSize: 10,
                          letterSpacing: 1.1, fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: VirilColors.black.withValues(alpha: .55),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: VirilColors.line),
                      ),
                      child: SelectableText(link,
                        style: const TextStyle(color: VirilColors.ice, fontSize: 11, height: 1.5)),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _copyLink(link),
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Скопировать ссылку'),
                        style: FilledButton.styleFrom(
                          backgroundColor: VirilColors.gold,
                          foregroundColor: VirilColors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ] else
                    const Text(
                      'Чтобы получить персональную ссылку, войди в зарегистрированный аккаунт Viril.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('КАК ПОЛУЧИТЬ НАГРАДУ',
                    style: TextStyle(color: VirilColors.gold, fontSize: 10,
                      letterSpacing: 1.1, fontWeight: FontWeight.w900)),
                  SizedBox(height: 12),
                  _ReferralStep(number: '01', text: 'Скопируй свою ссылку и отправь её другу.'),
                  _ReferralStep(number: '02', text: 'Друг открывает ссылку и создаёт новый аккаунт.'),
                  _ReferralStep(number: '03', text: 'После регистрации Viril начисляет по 1 V-Coin каждому.'),
                  SizedBox(height: 8),
                  Text(
                    'Награда начисляется один раз за нового пользователя. Самоприглашение и повторное получение бонуса не допускаются.',
                    style: TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _ReferralReward extends StatelessWidget {
  const _ReferralReward({required this.label, required this.amount});
  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: const TextStyle(color: VirilColors.muted,
        fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
      const SizedBox(height: 5),
      Text('$amount V-Coin', style: const TextStyle(color: VirilColors.gold,
        fontSize: 16, fontWeight: FontWeight.w900)),
    ],
  );
}

class _ReferralStep extends StatelessWidget {
  const _ReferralStep({required this.number, required this.text});
  final String number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(number, style: const TextStyle(color: VirilColors.gold,
          fontSize: 10, fontWeight: FontWeight.w900)),
        const SizedBox(width: 11),
        Expanded(child: Text(text, style: const TextStyle(
          color: VirilColors.ice, fontSize: 11, height: 1.4))),
      ],
    ),
  );
}

class _FutureTask extends StatelessWidget {
  const _FutureTask({required this.icon, required this.title, required this.subtitle});
  final IconData icon; final String title, subtitle;
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [
    Icon(icon, color: VirilColors.ice, size: 19), const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
      Text(subtitle, style: const TextStyle(color: VirilColors.muted, fontSize: 9)),
    ])),
    const Icon(Icons.lock_outline_rounded, color: VirilColors.muted, size: 16),
  ]));
}
