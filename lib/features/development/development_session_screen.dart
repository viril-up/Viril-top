import 'dart:async';
import '../../core/localization/viril_localizations.dart';
import 'package:flutter/material.dart';
import '../../core/data/viril_store.dart';
import '../../core/theme/viril_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../resources/data/resource_store.dart';
import '../resources/models/resource_item.dart';

class DevelopmentSessionScreen extends StatefulWidget {
  const DevelopmentSessionScreen({super.key, required this.domain, required this.title, required this.description, required this.instruction, required this.practiceId, required this.durationMinutes, required this.energyReward, required this.icon, required this.color, this.item, this.requiresTimer = true});
  final String domain, title, description, instruction, practiceId;
  final int durationMinutes, energyReward;
  final IconData icon;
  final Color color;
  final ResourceItem? item;
  final bool requiresTimer;
  @override State<DevelopmentSessionScreen> createState() => _DevelopmentSessionScreenState();
}
class _DevelopmentSessionScreenState extends State<DevelopmentSessionScreen> with WidgetsBindingObserver {
  Timer? _timer;
  late int _remaining = widget.durationMinutes * 60;
  bool _running = false, _finished = false;
  @override void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); VirilStore.instance.initialize(); }
  @override void dispose() { WidgetsBinding.instance.removeObserver(this); _timer?.cancel(); super.dispose(); }
  @override void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.inactive || state == AppLifecycleState.paused || state == AppLifecycleState.detached) && _running) {
      _timer?.cancel();
      if (mounted) setState(() { _running = false; _remaining = widget.durationMinutes * 60; });
    }
  }
  String get _time => '${(_remaining ~/ 60).toString().padLeft(2, '0')}:${(_remaining % 60).toString().padLeft(2, '0')}';
  void _start() {
    if (_finished || _running) return;
    setState(() => _running = true);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      if (_remaining <= 1) {
        timer.cancel();
        setState(() { _remaining = 0; _running = false; _finished = true; });
        _complete();
      } else { setState(() => _remaining--); }
    });
  }
  void _reset() { _timer?.cancel(); setState(() { _running = false; _finished = false; _remaining = widget.durationMinutes * 60; }); }
  Future<void> _complete() async {
    if (!_finished && mounted) setState(() => _finished = true);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VirilColors.stone,
        title: Text(context.tr('Практика выполнена?')),
        content: Text(widget.requiresTimer
            ? 'Таймер завершён. Подтверди, что действительно выполнил задание, прежде чем получить энергию.'
            : 'Ты отметил выполнение задания без таймера. Подтверди, что действительно выполнил практику, прежде чем получить энергию.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(context.tr('Не выполнил'))),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(context.tr('Да, выполнил'))),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      _reset();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('Награда не начислена. Можно пройти практику заново.'))));
      return;
    }
    final awarded = await VirilStore.instance.awardDevelopmentEnergy(
      domain: widget.domain,
      practiceId: widget.practiceId,
      practiceTitle: widget.title,
      energy: 1,
      durationMinutes: widget.requiresTimer ? widget.durationMinutes : 0,
      requiresTimer: widget.requiresTimer,
    );
    if (awarded && widget.item != null) {
      await ResourceStore.instance.setToolCompleted(widget.item!.id, true);
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: VirilColors.stone,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: .4, end: 1),
                duration: const Duration(milliseconds: 650),
                curve: Curves.elasticOut,
                builder: (context, value, child) => Transform.scale(scale: value, child: child),
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: .15),
                    border: Border.all(color: widget.color.withValues(alpha: .65), width: 1.5),
                  ),
                  child: Icon(Icons.check_rounded, color: widget.color, size: 42),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                awarded ? 'ПРАКТИКА ВЫПОЛНЕНА' : 'ПРАКТИКА ЗАВЕРШЕНА',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1),
              ),
              const SizedBox(height: 8),
              Text(
                awarded ? 'Ты завершил задание и получил энергию развития.' : 'Награда за эту практику сегодня уже получена.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5),
              ),
              if (awarded) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_energyIcon(widget.domain), color: widget.color, size: 24),
                    const SizedBox(width: 8),
                    Text('+1 ' + _energyDisplayName(widget.domain), style: TextStyle(color: widget.color, fontSize: 21, fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(context.tr(widget.domain) + ' ' + context.tr('развитие'), style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    Navigator.of(context).pop();
                  },
                  child: Text(context.tr('Продолжить')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final progress = widget.requiresTimer && widget.durationMinutes > 0 ? 1 - (_remaining / (widget.durationMinutes * 60)) : 0.0;
    final energyName = _energyDisplayName(widget.domain);
    return Scaffold(backgroundColor: VirilColors.voidBlack, appBar: AppBar(title: Text(context.tr('Задание развития')), backgroundColor: Colors.transparent),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
        GlassCard(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 34, height: 34, decoration: BoxDecoration(color: widget.color.withValues(alpha: .14), borderRadius: BorderRadius.circular(10)), child: Icon(_energyIcon(widget.domain), color: widget.color, size: 18)),
            const SizedBox(width: 9),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr(widget.domain).toUpperCase(), style: TextStyle(color: widget.color, fontSize: 8, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2), Text('+1 $energyName', style: TextStyle(color: widget.color, fontSize: 10, fontWeight: FontWeight.w800)),
            ])),
          ]),
          const SizedBox(height: 9), Text(context.tr(widget.title), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        ])),
        if (item != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [widget.color.withValues(alpha: .17), VirilColors.stone.withValues(alpha: .96)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: widget.color.withValues(alpha: .34)),
              boxShadow: [BoxShadow(color: widget.color.withValues(alpha: .07), blurRadius: 22, offset: const Offset(0, 7))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: widget.color.withValues(alpha: .16), borderRadius: BorderRadius.circular(11)),
                  child: Icon(Icons.lightbulb_rounded, color: widget.color, size: 21),
                ),
                const SizedBox(width: 11),
                Expanded(child: Text(context.tr('ГЛАВНАЯ ИДЕЯ'), style: TextStyle(color: widget.color, fontSize: 11, letterSpacing: 1.35, fontWeight: FontWeight.w900))),
                Icon(Icons.auto_awesome_rounded, color: widget.color.withValues(alpha: .65), size: 18),
              ]),
              const SizedBox(height: 15),
              Text(item.theory, style: const TextStyle(fontSize: 16, height: 1.8, letterSpacing: .1)),
            ]),
          ),
          const SizedBox(height: 10),
          GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('ТВОЁ ЗАДАНИЕ'), style: TextStyle(color: VirilColors.gold, fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12), Text(item.challenge, style: const TextStyle(fontSize: 15, height: 1.75, letterSpacing: .1)),
            const SizedBox(height: 12), Text(item.practice, style: TextStyle(color: widget.color, fontSize: 14, height: 1.7, fontWeight: FontWeight.w800)),
            Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent), child: ExpansionTile(tilePadding: EdgeInsets.zero, childrenPadding: EdgeInsets.zero,
              title: Text(context.tr('Пошаговая инструкция'), style: TextStyle(color: VirilColors.ice, fontSize: 13, fontWeight: FontWeight.w800)),
              children: [for (var i = 0; i < item.steps.length; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 22, height: 22, alignment: Alignment.center, decoration: BoxDecoration(color: widget.color.withValues(alpha: .14), borderRadius: BorderRadius.circular(7)), child: Text('${i + 1}', style: TextStyle(color: widget.color, fontSize: 10, fontWeight: FontWeight.w900))),
                const SizedBox(width: 8), Expanded(child: Text(item.steps[i], style: const TextStyle(fontSize: 14, height: 1.65, letterSpacing: .05))),
              ]))])),
            if (item.readingText != null) Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent), child: ExpansionTile(tilePadding: EdgeInsets.zero, childrenPadding: EdgeInsets.zero,
              title: Text(context.tr('Открыть материал для чтения'), style: TextStyle(color: VirilColors.ice, fontSize: 13, fontWeight: FontWeight.w800)),
              children: [Text(item.readingText!, style: const TextStyle(fontSize: 15, height: 1.8, letterSpacing: .1))])),
          ])),
        ] else ...[
          const SizedBox(height: 10), _SessionSection(title: 'КАК ВЫПОЛНИТЬ', icon: Icons.checklist_rounded, color: VirilColors.ice, text: widget.instruction),
        ],
        const SizedBox(height: 12),
        if (widget.requiresTimer) GlassCard(child: Column(children: [
          Text(context.tr('ВРЕМЯ ПРАКТИКИ'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12), Text(_time, style: const TextStyle(fontSize: 43, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10), ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: progress.clamp(0, 1), minHeight: 6, backgroundColor: VirilColors.line, valueColor: AlwaysStoppedAnimation(widget.color))),
          const SizedBox(height: 10), Text(context.tr(_running ? 'Сосредоточься на выполнении.' : _finished ? 'Время завершено.' : 'Запусти таймер, когда будешь готов.'), textAlign: TextAlign.center, style: const TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.4)),
          const SizedBox(height: 14), Row(children: [
            Expanded(child: FilledButton.icon(onPressed: _running || _finished ? null : _start, icon: const Icon(Icons.play_arrow_rounded), label: Text(context.tr(_running ? 'Выполняется' : 'Начать')))),
            const SizedBox(width: 8), OutlinedButton(onPressed: _running || _finished ? _reset : () => Navigator.of(context).pop(), child: Text(context.tr(_running || _finished ? 'Сбросить' : 'Назад'))),
          ]),
        ])) else GlassCard(child: Column(children: [
          Icon(Icons.task_alt_rounded, color: widget.color, size: 28), const SizedBox(height: 8),
          Text(context.tr('ВЫПОЛНИ ЗАДАНИЕ В СВОЁМ ТЕМПЕ'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          const SizedBox(height: 10), SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _finished ? null : _complete, icon: const Icon(Icons.check_rounded), label: Text(context.tr('Я выполнил задание')))),
        ])),
        if (widget.requiresTimer) ...[
          const SizedBox(height: 9), Text(context.tr('Если приложение свернуть или закрыть до завершения, таймер сбросится. Энергия начисляется после полного отсчёта и подтверждения выполнения.'), textAlign: TextAlign.center, style: TextStyle(color: VirilColors.muted, fontSize: 9, height: 1.5)),
        ],
      ]),
    );
  }
  IconData _energyIcon(String domain) {
    switch (domain) {
      case 'Физическое': return Icons.fitness_center_rounded;
      case 'Ментальное': return Icons.psychology_alt_rounded;
      case 'Интеллект': return Icons.auto_stories_rounded;
      default: return Icons.spa_rounded;
    }
  }

  String _energyDisplayName(String domain) {
    switch (domain) {
      case 'Физическое': return 'Сила';
      case 'Ментальное': return 'Ментальность';
      case 'Интеллект': return 'Интеллект';
      default: return 'Духовность';
    }
  }

}
class _SessionSection extends StatelessWidget {
  const _SessionSection({required this.title, required this.icon, required this.color, required this.text});
  final String title, text; final IconData icon; final Color color;
  @override Widget build(BuildContext context) => GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Icon(icon, color: color, size: 16), const SizedBox(width: 8), Text(context.tr(title), style: TextStyle(color: color, fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w900))]), const SizedBox(height: 9), Text(context.tr(text), style: const TextStyle(fontSize: 12, height: 1.6))]));
}

class DevelopmentBalanceScreen extends StatelessWidget {
  const DevelopmentBalanceScreen({super.key});
  static const domains = <_BalanceDomain>[
    _BalanceDomain('Физическое', 'Физическая энергия', Icons.fitness_center_rounded, VirilColors.lava, 'Зарегистрированные практики движения, координации и восстановления.'),
    _BalanceDomain('Ментальное', 'Ментальная энергия', Icons.psychology_alt_rounded, VirilColors.ice, 'Практики внимания, эмоциональной грамотности и осознанности.'),
    _BalanceDomain('Интеллект', 'Интеллектуальная энергия', Icons.auto_stories_rounded, VirilColors.gold, 'Обучение, чтение, анализ информации и решение задач.'),
    _BalanceDomain('Духовное', 'Духовная энергия', Icons.spa_rounded, VirilColors.violet, 'Работа с ценностями, самопознанием и осмысленными поступками.'),
  ];
  @override Widget build(BuildContext context) {
    final store = VirilStore.instance;
    return AnimatedBuilder(animation: store, builder: (context, _) {
      final total = domains.fold<int>(0, (sum, d) => sum + store.developmentEnergy(d.key));
      final since = DateTime.now().subtract(const Duration(days: 7));
      final recent = store.developmentSessions.where((e) => DateTime.tryParse(e['completedAt']?.toString() ?? '')?.isAfter(since) == true).toList();
      final active = recent.map((e) => DateTime.parse(e['completedAt'] as String)).map(store.dayKey).toSet().length.clamp(0, 7).toInt();
      final passive = 7 - active;
      final minutes = recent.fold<int>(0, (sum, e) => sum + ((e['durationMinutes'] as num?)?.toInt() ?? 0));
      return Scaffold(backgroundColor: VirilColors.voidBlack, appBar: AppBar(title: Text(context.tr('Баланс развития')), backgroundColor: Colors.transparent),
        body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
          GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.tr('ОБЩИЙ РЕСУРС РАЗВИТИЯ'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900)), const SizedBox(height: 8), Text('$total единиц', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)), Text(context.tr('Общий запас четырёх энергий'), style: TextStyle(color: VirilColors.muted, fontSize: 10)), const SizedBox(height: 14), Row(children: [Expanded(child: _BalanceMetric(value: recent.length.toString(), label: 'ПРАКТИК ЗА 7 ДНЕЙ')), const SizedBox(width: 7), Expanded(child: _BalanceMetric(value: '$active / 7', label: 'АКТИВНЫХ ДНЕЙ')), const SizedBox(width: 7), Expanded(child: _BalanceMetric(value: minutes.toString(), label: 'МИНУТ'))])])),
          const SizedBox(height: 12), for (final domain in domains) _BalanceDomainCard(domain: domain, store: store, totalEnergy: total),
          const SizedBox(height: 12), GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.tr('ИНТЕНСИВНОСТЬ И ПАССИВНОСТЬ'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w900)), const SizedBox(height: 10), Row(children: [Expanded(child: _BalanceMetric(value: '$active дней', label: 'С ПРАКТИКАМИ')), const SizedBox(width: 8), Expanded(child: _BalanceMetric(value: '$passive дней', label: 'БЕЗ ПРАКТИК'))]), const SizedBox(height: 10), ClipRRect(borderRadius: BorderRadius.circular(8), child: Row(children: [Expanded(flex: active == 0 ? 1 : active, child: Container(height: 8, color: VirilColors.ice)), Expanded(flex: passive == 0 ? 1 : passive, child: Container(height: 8, color: VirilColors.line))])), const SizedBox(height: 8), const Text('Интенсивность — количество завершённых сессий и время за последние 7 дней. Пассивность — дни без зарегистрированных практик. Это статистика использования Viril, а не оценка твоих способностей.', style: TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.5))])),
          const SizedBox(height: 12), GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.tr('ПОСЛЕДНИЕ ПРАКТИКИ'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w900)), const SizedBox(height: 8), if (store.developmentSessions.isEmpty) Text(context.tr('Завершённые практики появятся здесь. Пока статистика не содержит данных.'), style: TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5)) else for (final entry in store.developmentSessions.take(12)) _BalanceHistoryRow(entry: entry, domain: domains.firstWhere((d) => d.key == entry['domain'], orElse: () => domains.first))])),
        ]),
      );
    });
  }
}
String _balanceEnergyName(String domain) {
  switch (domain) {
    case 'Физическое': return 'Силы';
    case 'Ментальное': return 'Ментальности';
    case 'Интеллект': return 'Интеллекта';
    default: return 'Духовности';
  }
}
class _BalanceDomain {
  const _BalanceDomain(this.key, this.title, this.icon, this.color, this.benefit);
  final String key, title, benefit; final IconData icon; final Color color;
}
class _BalanceDomainCard extends StatelessWidget {
  const _BalanceDomainCard({required this.domain, required this.store, required this.totalEnergy});
  final _BalanceDomain domain; final VirilStore store; final int totalEnergy;
  @override Widget build(BuildContext context) {
    final xp = store.developmentEnergy(domain.key), level = store.developmentLevel(domain.key), progress = store.developmentLevelProgress(domain.key);
    final share = totalEnergy == 0 ? 0 : (xp * 100 / totalEnergy).round();
    final count = store.developmentSessionsCount(domain.key), minutes = store.developmentMinutes(domain.key);
    return GlassCard(margin: const EdgeInsets.only(bottom: 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Container(width: 40, height: 40, decoration: BoxDecoration(color: domain.color.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)), child: Icon(domain.icon, color: domain.color)), const SizedBox(width: 10), Expanded(child: Text(context.tr(domain.title), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900))), Text('УРОВЕНЬ $level', style: TextStyle(color: domain.color, fontSize: 10, fontWeight: FontWeight.w900))]),
      const SizedBox(height: 12), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('$xp ' + _balanceEnergyName(domain.key), style: const TextStyle(color: VirilColors.muted, fontSize: 10)), Text(level >= 100 ? 'Максимум' : '$progress / 10 до следующего уровня', style: TextStyle(color: domain.color, fontSize: 9, fontWeight: FontWeight.w700))]),
      const SizedBox(height: 6), ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: level >= 100 ? 1 : progress / 10, minHeight: 7, backgroundColor: VirilColors.line, valueColor: AlwaysStoppedAnimation(domain.color))),
      const SizedBox(height: 10), Row(children: [Expanded(child: _BalanceMetric(value: count.toString(), label: 'ПРАКТИК ЗА 7 ДНЕЙ')), const SizedBox(width: 7), Expanded(child: _BalanceMetric(value: minutes.toString(), label: 'МИНУТ ЗА 7 ДНЕЙ')), const SizedBox(width: 7), Expanded(child: _BalanceMetric(value: '$share%', label: 'ДОЛЯ ЭНЕРГИИ'))]),
      const SizedBox(height: 9), Text(context.tr(domain.benefit), style: const TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.45)),
    ]));
  }
}
class _BalanceMetric extends StatelessWidget {
  const _BalanceMetric({required this.value, required this.label});
  final String value, label;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9), decoration: BoxDecoration(color: VirilColors.stoneLight.withValues(alpha: .45), borderRadius: BorderRadius.circular(11), border: Border.all(color: VirilColors.line)), child: Column(children: [Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: VirilColors.ice, fontSize: 13, fontWeight: FontWeight.w900)), const SizedBox(height: 3), Text(context.tr(label), textAlign: TextAlign.center, style: const TextStyle(color: VirilColors.muted, fontSize: 7, letterSpacing: .5, fontWeight: FontWeight.w800))]));
}
class _BalanceHistoryRow extends StatelessWidget {
  const _BalanceHistoryRow({required this.entry, required this.domain});
  final Map<String, dynamic> entry; final _BalanceDomain domain;
  @override Widget build(BuildContext context) {
    final date = DateTime.tryParse(entry['completedAt']?.toString() ?? '');
    final dateLabel = date == null ? '—' : date.day.toString().padLeft(2, '0') + '.' + date.month.toString().padLeft(2, '0');
    final minutes = (entry['durationMinutes'] as num?)?.toInt() ?? 0;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: [Icon(domain.icon, color: domain.color, size: 17), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(entry['title']?.toString() ?? entry['practiceId']?.toString() ?? 'Практика', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)), Text(context.tr(domain.title) + ' · ' + minutes.toString() + ' мин · ' + dateLabel, style: const TextStyle(color: VirilColors.muted, fontSize: 8))])), Text('+' + entry['energy'].toString() + ' ' + _balanceEnergyName(domain.key), style: TextStyle(color: domain.color, fontSize: 9, fontWeight: FontWeight.w900))]));
  }
}
