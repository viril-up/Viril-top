import 'package:flutter/material.dart';
import '../../../core/data/viril_store.dart';
import '../../../core/theme/viril_colors.dart';
import '../../../core/widgets/glass_card.dart';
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
        ('Микропауза для тела', 'Сделай короткую паузу от экрана: мягко подвигайся и выбери удобное положение.', 3),
        ('Карта самочувствия', 'Отметь, что сегодня помогает тебе чувствовать себя бодрее, и выбери один бережный шаг.', 5),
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
        ('Переключение внимания', 'Переведи внимание с одной задачи на окружающие звуки, затем вернись к делу.', 3),
        ('Разбор переживания', 'Опиши ситуацию, назови чувство и выбери один конструктивный следующий шаг.', 5),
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
        ('Вопрос исследователя', 'Сформулируй вопрос по новой теме и найди ответ в надёжном источнике.', 10),
        ('Три связи', 'Свяжи новую идею с тремя знакомыми фактами и объясни, что между ними общего.', 5),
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
        ('Поступок по ценности', 'Выбери важную ценность и придумай небольшой добрый поступок, который её отражает.', 5),
        ('Взгляд со стороны', 'Вспомни небольшой выбор за день и запиши, какой принцип помог тебе его сделать.', 5),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) {
    final info = _domains[domain]!;
    final store = VirilStore.instance;
    final tools = ResourceItem.catalog.where((item) => info.toolCategories.contains(item.category) && !info.practices.any((practice) => _normalizePracticeTitle(practice.$1) == _normalizePracticeTitle(item.title))).toList();
    return Scaffold(
      backgroundColor: VirilColors.voidBlack,
      appBar: AppBar(title: Text(domain), backgroundColor: Colors.transparent),
      body: AnimatedBuilder(animation: store, builder: (context, _) {
        final done = store.hasCompletedDevelopmentToday(domain);
        return ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
          Row(children: [
            Expanded(child: Text('ИНСТРУМЕНТЫ РАЗВИТИЯ', style: TextStyle(color: info.color, letterSpacing: 1.5, fontSize: 11, fontWeight: FontWeight.w900))),
            const Text('1 задание без таймера в день · таймерные без лимита', style: TextStyle(color: VirilColors.muted, fontSize: 9)),
          ]),
          const SizedBox(height: 10),
          Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(color: VirilColors.stone.withValues(alpha: .75), borderRadius: BorderRadius.circular(15), border: Border.all(color: done ? info.color.withValues(alpha: .45) : VirilColors.line)),
            child: Row(children: [
              Icon(done ? Icons.check_circle_rounded : info.icon, color: info.color, size: 20), const SizedBox(width: 10),
              Expanded(child: Text(done ? 'Энергия на сегодня получена. Новая практика откроется завтра.' : 'Выбери одно задание и получи +1 ${_energyName(domain)}.', style: const TextStyle(fontSize: 11, height: 1.4, color: Colors.white))),
            ])),
          const SizedBox(height: 14),
          for (final p in info.practices)
            _PracticeCard(domain: domain, title: p.$1, description: p.$2, minutes: p.$3, color: info.color, completedToday: done, requiresTimer: _practiceUsesTimer(domain, p.$1)),
          for (final item in tools)
            _DirectionToolCard(item: item, color: info.color, domain: domain, completedToday: done, requiresTimer: _practiceUsesTimer(domain, p.$1)),
        ]);
      }),
    );
  }
  static String _energyName(String domain) {
    switch (domain) {
      case 'Физическое': return 'Силу';
      case 'Ментальное': return 'Ментальность';
      case 'Интеллект': return 'Интеллект';
      default: return 'Духовность';
    }
  }

  static bool _practiceUsesTimer(String domain, String title) {
    if (domain == 'Физическое') {
      return title.contains('Разминка') || title.contains('Прогулка') || title.contains('Восстановление') || title.contains('Баланс') || title.contains('Микропауза');
    }
    if (domain == 'Ментальное') {
      return title.contains('Пауза осознанности') || title.contains('концентрации') || title.contains('Цифровая пауза') || title.contains('Переключение внимания');
    }
    if (domain == 'Интеллект') {
      return title.contains('Чтение') || title.contains('Изучение языка') || title.contains('концентрации') || title.contains('Логическая задача') || title.contains('Фейнмана') || title.contains('исследователя');
    }
    if (domain == 'Духовное') return title.contains('созерцание') || title.contains('Размышление о дне');
    return false;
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

String _normalizePracticeTitle(String value) => value.toLowerCase().replaceAll(RegExp(r'[^a-zа-я0-9]', caseSensitive: false), '');

class _DirectionToolCard extends StatelessWidget {
  const _DirectionToolCard({required this.item, required this.color, required this.domain, required this.completedToday});
  final ResourceItem item; final Color color; final String domain; final bool completedToday;
  @override Widget build(BuildContext context) {
    final minutes = int.tryParse(RegExp(r'\d+').firstMatch(item.duration)?.group(0) ?? '') ?? 10;
    final timed = item.category == 'Осознанность' || item.title.toLowerCase().contains('дых') || item.title.toLowerCase().contains('медитац');
    return _ActionCard(title: item.title, meta: timed ? 'ТАЙМЕР · $minutes МИН' : 'ПРАКТИЧЕСКОЕ ЗАДАНИЕ', icon: item.icon, color: color, completedToday: timed ? false : completedToday,
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DevelopmentSessionScreen(
        domain: domain, title: item.title, description: item.subtitle, instruction: item.practice,
        practiceId: 'tool-${item.id}', durationMinutes: timed ? minutes.clamp(1, 60).toInt() : 0,
        energyReward: 1, icon: item.icon, color: color, item: item, requiresTimer: timed,
      ))));
  }
}
class _PracticeCard extends StatelessWidget {
  const _PracticeCard({required this.domain, required this.title, required this.description, required this.minutes, required this.color, required this.completedToday, required this.requiresTimer});
  final String domain, title, description; final int minutes; final Color color; final bool completedToday, requiresTimer;
  @override Widget build(BuildContext context) => _ActionCard(title: title,
    meta: requiresTimer ? 'ТАЙМЕР · $minutes МИН' : 'БЕЗ ТАЙМЕРА',
    icon: requiresTimer ? Icons.timer_rounded : Icons.bolt_rounded, color: color, completedToday: requiresTimer ? false : completedToday,
    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DevelopmentSessionScreen(
      domain: domain, title: title, description: description, instruction: description,
      practiceId: 'practice-$domain-$title', durationMinutes: requiresTimer ? minutes : 0,
      energyReward: 1, icon: requiresTimer ? Icons.timer_rounded : Icons.bolt_rounded, color: color, requiresTimer: requiresTimer,
    ))));
}
class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.title, required this.meta, required this.icon, required this.color, required this.completedToday, required this.onTap});
  final String title, meta; final IconData icon; final Color color; final bool completedToday; final VoidCallback onTap;
  @override Widget build(BuildContext context) => Opacity(opacity: completedToday ? .48 : 1, child: InkWell(
    onTap: completedToday ? null : onTap, borderRadius: BorderRadius.circular(17),
    child: GlassCard(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: .25))), child: Icon(icon, color: color, size: 21)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5), Text(completedToday ? 'СЛЕДУЮЩАЯ ПРАКТИКА ЗАВТРА' : meta, style: TextStyle(color: color, fontSize: 8, letterSpacing: .65, fontWeight: FontWeight.w900)),
        ])),
        const SizedBox(width: 6), Icon(completedToday ? Icons.lock_rounded : Icons.chevron_right_rounded, color: color, size: 19),
      ]),
    ),
  ));
}
