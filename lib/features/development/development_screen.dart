import 'package:flutter/material.dart';
import '../../core/localization/viril_localizations.dart';
import '../../core/widgets/viril_staggered_list.dart';
import '../../core/theme/viril_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/section_cover_card.dart';
import 'domains/domain_detail_screen.dart';
import '../workouts/workouts_screen.dart';
import 'personal_dictionary_screen.dart';
import 'running_screen.dart';
import 'meditation_screen.dart';

class DevelopmentScreen extends StatelessWidget {
  const DevelopmentScreen({super.key});

  @override
  Widget build(BuildContext context) => VirilStaggeredList(pageIndex: 1, 
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
    children: [
      SectionCoverCard(
        title: context.tr('Тренировки'),
        imagePath: 'assets/section_cards/training/training.png',
        accent: VirilColors.lava,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WorkoutsScreen())),
      ),
      SectionCoverCard(
        title: context.tr('Бег'),
        imagePath: 'assets/section_cards/running/running.png',
        accent: VirilColors.lava,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RunningScreen())),
      ),
      SectionCoverCard(
        title: context.tr('Медитация'),
        imagePath: 'assets/section_cards/meditation/meditation.png',
        accent: VirilColors.ice,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MeditationScreen())),
      ),
      SectionCoverCard(
        title: context.tr('Мой словарь'),
        imagePath: 'assets/section_cards/my_dictionary/my_dictionary.png',
        accent: VirilColors.gold,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PersonalDictionaryScreen()),
        ),
      ),
      SectionCoverCard(
        title: context.tr('Саморазвитие'),
        imagePath: 'assets/section_cards/self_development/self-development.png',
        accent: VirilColors.gold,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DevelopmentDirectionsScreen())),
      ),
    ],
  );
}

class DevelopmentDirectionsScreen extends StatelessWidget {
  const DevelopmentDirectionsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VirilColors.voidBlack,
    appBar: AppBar(title: Text(context.tr('Саморазвитие')), backgroundColor: Colors.transparent),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      children: const [
        _DirectionCard(icon: Icons.fitness_center_rounded, title: context.tr('Физическое развитие'), color: VirilColors.lava, domain: 'Физическое'),
        _DirectionCard(icon: Icons.psychology_alt_rounded, title: context.tr('Ментальное развитие'), color: VirilColors.ice, domain: 'Ментальное'),
        _DirectionCard(icon: Icons.auto_stories_rounded, title: context.tr('Интеллектуальное развитие'), color: VirilColors.gold, domain: 'Интеллект'),
        _DirectionCard(icon: Icons.spa_rounded, title: context.tr('Духовное развитие'), color: VirilColors.violet, domain: 'Духовное'),
      ],
    ),
  );
}

class _DirectionCard extends StatelessWidget {
  const _DirectionCard({required this.icon, required this.title, required this.color, required this.domain});
  final IconData icon;
  final String title, domain;
  final Color color;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(22),
    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DomainDetailScreen(domain: domain))),
    child: GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(13), border: Border.all(color: color.withValues(alpha: .3))),
          child: Icon(icon, color: color, size: 21),
        ),
        const SizedBox(width: 13),
        Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
      ]),
    ),
  );
}


