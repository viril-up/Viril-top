import 'package:flutter/material.dart';
import '../../core/localization/viril_localizations.dart';

import '../../core/data/viril_store.dart';
import '../../core/models/viril_task.dart';
import '../../core/theme/viril_colors.dart';
import '../../core/widgets/glass_card.dart';

class PlanHistoryScreen extends StatelessWidget {
  const PlanHistoryScreen({super.key});

  String _dateLabel(DateTime date) =>
      date.day.toString().padLeft(2, '0') + '.' +
      date.month.toString().padLeft(2, '0') + '.' + date.year.toString();

  @override
  Widget build(BuildContext context) {
    final tasks = VirilStore.instance.tasks;
    final grouped = <String, List<VirilTask>>{};
    for (final task in tasks) {
      grouped.putIfAbsent(task.dayKey, () => <VirilTask>[]).add(task);
    }
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: VirilColors.voidBlack,
      appBar: AppBar(
        title: const Text(context.tr('История планов')),
        backgroundColor: VirilColors.voidBlack,
      ),
      body: SafeArea(
        child: dates.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.history_rounded, color: VirilColors.muted, size: 42),
                      SizedBox(height: 12),
                      Text(context.tr('История пока пуста'),
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      SizedBox(height: 5),
                      Text(context.tr('Здесь будут храниться планы за прошлые дни, недели, месяцы и годы.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: VirilColors.muted, fontSize: 12, height: 1.4)),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  const Text(context.tr('ВЫПОЛНЕННЫЕ И НЕВЫПОЛНЕННЫЕ ПЛАНЫ'),
                    style: TextStyle(
                      color: VirilColors.gold, fontSize: 10,
                      letterSpacing: 1.3, fontWeight: FontWeight.w900,
                    )),
                  const SizedBox(height: 10),
                  for (final key in dates)
                    Builder(builder: (context) {
                      final date = DateTime.parse(key);
                      final dayTasks = grouped[key]!;
                      final completed = dayTasks.where((task) => task.completed).length;
                      final earnedXp = dayTasks.where((task) => task.completed)
                          .fold<int>(0, (sum, task) => sum + task.xpReward);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PlanHistoryDayScreen(
                                  date: date,
                                  tasks: List<VirilTask>.unmodifiable(dayTasks),
                                ),
                              ),
                            ),
                            child: GlassCard(
                              radius: 16,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                              child: Row(children: [
                                Container(
                                  width: 40, height: 40,
                                  decoration: BoxDecoration(
                                    color: VirilColors.ice.withValues(alpha: .10),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.calendar_month_rounded,
                                    color: VirilColors.ice, size: 21),
                                ),
                                const SizedBox(width: 11),
                                Expanded(child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_dateLabel(date),
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 3),
                                    Text(completed.toString() + ' из ' + dayTasks.length.toString() +
                                      ' выполнено · ' + earnedXp.toString() + ' XP',
                                      style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
                                  ],
                                )),
                                const Icon(Icons.chevron_right_rounded,
                                  color: VirilColors.muted, size: 22),
                              ]),
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }
}

class PlanHistoryDayScreen extends StatelessWidget {
  const PlanHistoryDayScreen({
    super.key,
    required this.date,
    required this.tasks,
  });

  final DateTime date;
  final List<VirilTask> tasks;

  String get _dateLabel =>
      date.day.toString().padLeft(2, '0') + '.' +
      date.month.toString().padLeft(2, '0') + '.' + date.year.toString();

  String _periodLabel(String period) {
    switch (period) {
      case 'week': return 'НЕДЕЛЯ';
      case 'month': return 'МЕСЯЦ';
      case 'year': return 'ГОД';
      default: return 'ДЕНЬ';
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordered = [...tasks]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final completed = ordered.where((task) => task.completed).length;
    final xp = ordered.where((task) => task.completed)
        .fold<int>(0, (sum, task) => sum + task.xpReward);

    return Scaffold(
      backgroundColor: VirilColors.voidBlack,
      appBar: AppBar(
        title: Text(_dateLabel),
        backgroundColor: VirilColors.voidBlack,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          GlassCard(
            child: Row(children: [
              const Icon(Icons.task_alt_rounded, color: VirilColors.ice, size: 25),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(completed.toString() + ' из ' + ordered.length.toString() + ' выполнено',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text('Получено ' + xp.toString() + ' XP',
                    style: const TextStyle(color: VirilColors.ice, fontSize: 11, fontWeight: FontWeight.w800)),
                ],
              )),
            ]),
          ),
          const SizedBox(height: 12),
          for (final task in ordered)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                radius: 15,
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                child: Row(children: [
                  Icon(
                    task.completed ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    color: task.completed ? const Color(0xFF43C58A) : VirilColors.lava,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(task.title,
                        style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w800,
                          color: task.completed ? VirilColors.muted : VirilColors.text,
                          decoration: task.completed ? TextDecoration.lineThrough : TextDecoration.none,
                        )),
                      const SizedBox(height: 3),
                      Text(_periodLabel(task.period),
                        style: const TextStyle(
                          color: VirilColors.muted, fontSize: 9,
                          letterSpacing: .9, fontWeight: FontWeight.w800,
                        )),
                    ],
                  )),
                  const SizedBox(width: 8),
                  Text(task.completed ? '+' + task.xpReward.toString() + ' XP' : '0 XP',
                    style: TextStyle(
                      color: task.completed ? VirilColors.ice : VirilColors.lava,
                      fontSize: 11, fontWeight: FontWeight.w900,
                    )),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
