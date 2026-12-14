import 'package:flutter/material.dart';
import '../../../core/data/viril_store.dart';
import '../../../core/theme/viril_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../resources/data/resource_store.dart';
import '../../resources/models/resource_item.dart';
import '../development_session_screen.dart';

class DomainDetailScreen extends StatelessWidget {
  const DomainDetailScreen({super.key, required this.domain});
  final String domain;

  static const Map<String, _DomainInfo> _domains = {
    'Физическое': _DomainInfo(
      subtitle: 'Сила начинается с осознанного движения',
      description: 'Развивай выносливость, координацию и заботу о теле. Выбирай комфортную нагрузку, уделяй внимание технике и восстановлению.',
      icon: Icons.fitness_center_rounded,
      color: VirilColors.lava,
      toolCategories: ['Благополучие', 'Практические навыки'],
      practices: [
        ('Разминка и лёгкая подвижность', 'Мягко разогрей суставы и мышцы комфортными движениями.', 5),
        ('Прогулка с наблюдением', 'Пройдись в удобном темпе и обрати внимание на дыхание и окружающую среду.', 10),
        ('Восстановление и расслабление', 'Сделай спокойную паузу, расслабь плечи и оцени самочувствие.', 5),
        ('Баланс и координация', 'Выполни несколько безопасных упражнений на равновесие рядом с опорой.', 5),
        ('Осознанная осанка', 'Заметь положение тела во время обычного занятия и мягко скорректируй удобную позу.', 5),
        ('План движения на день', 'Выбери посильную прогулку или короткую двигательную паузу и запланируй её.', 5),
      ],
    ),
    'Ментальное': _DomainInfo(
      subtitle: 'Ясность — навык, который можно тренировать',
      description: 'Учись замечать своё состояние, управлять вниманием и спокойно разбирать сложные ситуации.',
      icon: Icons.psychology_alt_rounded,
      color: VirilColors.ice,
      toolCategories: ['Осознанность', 'Эмоции', 'Эмоциональный интеллект', 'Благополучие', 'Отношения', 'Цифровая дисциплина', 'Общение', 'Коммуникация', 'Речь и коммуникация'],
      practices: [
        ('Пауза осознанности', 'На несколько минут спокойно наблюдай за дыханием и возвращай внимание, если отвлёкся.', 5),
        ('Дневник мыслей', 'Запиши событие, свою мысль и ещё одно возможное объяснение.', 10),
        ('Практика концентрации', 'Удели одному спокойному делу время без переключения между задачами.', 15),
        ('Проверка эмоционального состояния', 'Назови эмоцию, отметь её причину и выбери спокойный следующий шаг.', 5),
        ('Цифровая пауза', 'На время практики отложи уведомления и выполни одно выбранное занятие.', 10),
        ('Осознанное слушание', 'Выслушай короткий рассказ, не перебивая, затем перескажи главную мысль.', 5),
      ],
    ),
    'Интеллект': _DomainInfo(
      subtitle: 'Любознательность превращает знания в силу',
      description: 'Развивай кругозор, речь, критическое мышление и способность учиться самостоятельно.',
      icon: Icons.auto_stories_rounded,
      color: VirilColors.gold,
      toolCategories: ['Речь и интеллект', 'Мышление', 'Обучение', 'Внимание', 'Наука', 'История', 'Информационная грамотность', 'Решение проблем', 'Практические навыки', 'Профориентация', 'Стратегия', 'Планирование', 'Финансовая грамотность', 'Экология'],
      practices: [
        ('Чтение с заметками', 'Прочитай небольшой фрагмент и запиши главную мысль своими словами.', 15),
        ('Изучение языка', 'Повтори несколько слов и составь с ними собственные предложения.', 10),
        ('Разбор одной идеи', 'Проверь аргументы, отдели факты от мнений и найди альтернативное объяснение.', 10),
        ('Тренировка памяти', 'Изучи короткий список фактов, закрой его и восстанови содержание по памяти.', 5),
        ('Логическая задача', 'Реши одну задачу и объясни ход рассуждений по шагам.', 10),
        ('Метод Фейнмана', 'Объясни изученную тему простыми словами так, будто рассказываешь новичку.', 10),
      ],
    ),
    'Духовное': _DomainInfo(
      subtitle: 'Ценности помогают выбирать направление',
      description: 'Исследуй свои ценности, укрепляй благодарность и находи смысл в ежедневных поступках.',
      icon: Icons.spa_rounded,
      color: VirilColors.violet,
      toolCategories: ['Самопознание', 'Философия', 'Творчество', 'Кругозор', 'Мудрость', 'Культура', 'Командная работа'],
      practices: [
        ('Личные ценности', 'Выбери одну ценность и опиши конкретный поступок, который ей соответствует.', 10),
        ('Практика благодарности', 'Запиши три конкретные вещи, за которые ты благодарен сегодня.', 5),
        ('Добрый поступок', 'Продумай и выполни небольшое полезное действие, уважая границы другого человека.', 5),
        ('Размышление о дне', 'Вспомни один важный момент дня и запиши, чему он тебя научил.', 10),
        ('Личный принцип', 'Сформулируй принцип, который помогает тебе принимать решения, и приведи пример.', 10),
        ('Тихое созерцание', 'Проведи несколько минут без отвлечений, спокойно наблюдая за мыслями и окружением.', 5),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) {
    final info = _domains[domain]!;
    return Scaffold(
      
      appBar: AppBar(title: Text(domain), backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 58, height: 58,
              decoration: BoxDecoration(
                color: info.color.withValues(alpha: .13),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: info.color.withValues(alpha: .35)),
              ),
              child: Icon(info.icon, color: info.color, size: 30),
            ),
            const SizedBox(height: 16),
            Text(info.subtitle, style: TextStyle(color: info.color, fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(info.description, style: const TextStyle(color: VirilColors.muted, height: 1.55, fontSize: 13)),
          ])),
          const SizedBox(height: 22),
          const Text('ПРАКТИКИ', style: TextStyle(color: VirilColors.gold, letterSpacing: 2, fontSize: 10, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          for (final practice in info.practices)
            _PracticeCard(domain: domain, title: practice.$1, description: practice.$2, minutes: practice.$3, color: info.color),
          const SizedBox(height: 18),
          const Text('ИНСТРУМЕНТЫ РАЗВИТИЯ', style: TextStyle(color: VirilColors.gold, letterSpacing: 1.8, fontSize: 10, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          for (final item in ResourceItem.catalog.where((item) => info.toolCategories.contains(item.category)))
            _DirectionToolCard(item: item, color: info.color, domain: domain),
        ],
      ),
    );
  }
}

class _DomainInfo {
  const _DomainInfo({
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.color,
    required this.practices,
    required this.toolCategories,
  });
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;
  final List<(String, String, int)> practices;
  final List<String> toolCategories;
}

class _DirectionToolCard extends StatelessWidget {
  const _DirectionToolCard({required this.item, required this.color, required this.domain});
  final ResourceItem item;
  final Color color;
  final String domain;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () {
      ResourceStore.instance.initialize();
      final minutes = int.tryParse(RegExp(r'\d+').firstMatch(item.duration)?.group(0) ?? '') ?? 10;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => DevelopmentSessionScreen(
        domain: domain, title: item.title, description: item.subtitle, instruction: item.practice,
        practiceId: 'tool-${item.id}', durationMinutes: minutes.clamp(3, 60).toInt(),
        energyReward: minutes >= 15 ? 3 : minutes >= 10 ? 2 : 1,
        icon: item.icon, color: color, item: item,
      )));
    },
    child: GlassCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      child: Row(children: [
        Icon(item.icon, color: color, size: 21),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(item.subtitle, style: const TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.35)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: VirilColors.gold, size: 19),
      ]),
    ),
  );
}

class _PracticeCard extends StatelessWidget {
  const _PracticeCard({required this.domain, required this.title, required this.description, required this.minutes, required this.color});
  final String domain, title, description;
  final int minutes;
  final Color color;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DevelopmentSessionScreen(
      domain: domain, title: title, description: description,
      instruction: description, practiceId: 'practice-$domain-$title',
      durationMinutes: minutes, energyReward: minutes >= 15 ? 3 : minutes >= 10 ? 2 : 1,
      icon: Icons.timer_rounded, color: color,
    ))),
    child: GlassCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      child: Row(children: [
        Icon(Icons.timer_rounded, color: color, size: 21),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(description, style: const TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.35)),
          const SizedBox(height: 6),
          Text('$minutes МИНУТ · +${minutes >= 15 ? 3 : minutes >= 10 ? 2 : 1} XP', style: TextStyle(color: color, fontSize: 8, letterSpacing: .7, fontWeight: FontWeight.w900)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: VirilColors.gold, size: 19),
      ]),
    ),
  );
}
