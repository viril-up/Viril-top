import 'package:flutter/material.dart';
import '../../core/theme/viril_colors.dart';
import '../../core/widgets/glass_card.dart';

class IntellectualPauseScreen extends StatelessWidget {
  const IntellectualPauseScreen({super.key});

  static const categories = <_PauseCategory>[
    _PauseCategory('Логика', 'Задачи и закономерности', Icons.psychology_alt_rounded, Color(0xFF75B9FF), 'logic'),
    _PauseCategory('Память', 'Тренировка запоминания', Icons.memory_rounded, Color(0xFF9B8CFF), 'memory'),
    _PauseCategory('Словесные игры', 'Слова и значения', Icons.text_fields_rounded, Color(0xFF65C8B5), 'words'),
    _PauseCategory('Математика', 'Числа и вычисления', Icons.calculate_rounded, Color(0xFFFFB36B), 'math'),
    _PauseCategory('Эрудиция', 'Знания об окружающем мире', Icons.public_rounded, Color(0xFF75A9E8), 'trivia'),
    _PauseCategory('Внимательность', 'Наблюдательность и детали', Icons.visibility_rounded, Color(0xFFE59BCE), 'attention'),
    _PauseCategory('Креативность', 'Нестандартные идеи', Icons.lightbulb_rounded, Color(0xFFE6C46D), 'creative'),
    _PauseCategory('Изучение языков', 'Слова и перевод', Icons.translate_rounded, Color(0xFF79C6E8), 'languages'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VirilColors.voidBlack,
    appBar: AppBar(title: const Text('Интеллектуальная пауза'), backgroundColor: Colors.transparent),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      children: [
        _PauseDirectionCard(category: categories[0]),
        _PauseDirectionCard(category: categories[1]),
        _PauseDirectionCard(category: categories[2]),
        _PauseDirectionCard(category: categories[3]),
        _PauseDirectionCard(category: categories[4]),
        _PauseDirectionCard(category: categories[5]),
        _PauseDirectionCard(category: categories[6]),
        _PauseDirectionCard(category: categories[7]),
      ],
    ),
  );
}

class _PauseCategory {
  const _PauseCategory(this.title, this.subtitle, this.icon, this.color, this.id);
  final String title, subtitle, id;
  final IconData icon;
  final Color color;
}

class _PauseDirectionCard extends StatelessWidget {
  const _PauseDirectionCard({required this.category});
  final _PauseCategory category;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(22),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _CategoryScreen(category: category)),
    ),
    child: GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: category.color.withValues(alpha: .13),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: category.color.withValues(alpha: .3)),
          ),
          child: Icon(category.icon, color: category.color, size: 21),
        ),
        const SizedBox(width: 13),
        Expanded(child: Text(
          category.title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        )),
      ]),
    ),
  );
}

class _CategoryScreen extends StatelessWidget {
  const _CategoryScreen({required this.category});
  final _PauseCategory category;

  static const names = ['Быстрый раунд', 'Проверь себя', 'Серия заданий', 'Испытание'];
  static const subtitles = ['Короткая разминка на пару минут', 'Небольшая проверка знаний', 'Несколько заданий подряд', 'Задание повышенной сложности'];
  static const icons = [Icons.bolt_rounded, Icons.quiz_rounded, Icons.layers_rounded, Icons.workspace_premium_rounded];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VirilColors.voidBlack,
    appBar: AppBar(title: Text(category.title), backgroundColor: Colors.transparent),
    body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(21), gradient: LinearGradient(colors: [category.color.withValues(alpha: .2), const Color(0xFF151B25), const Color(0xFF0E131B)]), border: Border.all(color: category.color.withValues(alpha: .25))),
        child: Row(children: [
          Icon(category.icon, color: category.color, size: 32),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(category.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            const Text('Выбери формат и начни играть. Задания работают офлайн.', style: TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.4)),
          ])),
        ]),
      ),
      const SizedBox(height: 18),
      const Text('ИГРЫ И ЗАДАНИЯ', style: TextStyle(color: VirilColors.muted, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900)),
      const SizedBox(height: 10),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: names.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 11, mainAxisSpacing: 11, childAspectRatio: .98),
        itemBuilder: (context, index) => _SquareTile(
          title: names[index], subtitle: subtitles[index], icon: icons[index], color: category.color, footer: 'ИГРАТЬ',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _QuizScreen(category: category, round: index))),
        ),
      ),
    ]),
  );
}


class _SquareTile extends StatelessWidget {
  const _SquareTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.footer,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String footer;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Ink(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: .18),
            const Color(0xFF171D27),
            const Color(0xFF10151D),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: .22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .18),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 23),
            ),
            const Spacer(),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: VirilColors.muted,
                fontSize: 9,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Text(
                  footer,
                  style: TextStyle(
                    color: color,
                    fontSize: 8,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                Icon(Icons.arrow_forward_rounded, color: color, size: 15),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Question {
  const _Question(this.prompt, this.answers, this.correct, this.explanation);
  final String prompt, explanation;
  final List<String> answers;
  final int correct;
}

const Map<String, List<_Question>> _bank = {
  'logic': [
    _Question('Какое число продолжает ряд: 2, 4, 8, 16, ...?', ['24', '30', '32', '36'], 2, 'Каждое следующее число в два раза больше предыдущего.'),
    _Question('У всех роз есть цветы. Что из этого точно следует?', ['У роз есть цветы', 'Все цветы — розы', 'Все розы красные', 'Розы не цветут'], 0, 'Это единственное утверждение, которое прямо следует из условия.'),
    _Question('Что лишнее: квадрат, треугольник, круг, куб?', ['Квадрат', 'Треугольник', 'Круг', 'Куб'], 3, 'Куб — объёмная фигура, остальные плоские.'),
  ],
  'memory': [
    _Question('В последовательности 4 — 1 — 7 — 3 какое число было третьим?', ['1', '3', '4', '7'], 3, 'Третьим в последовательности было число 7.'),
    _Question('Какой предмет не относится к кухонной утвари?', ['Ложка', 'Вилка', 'Компас', 'Тарелка'], 2, 'Компас — навигационный прибор.'),
    _Question('Сколько букв в слове «ПАМЯТЬ»?', ['5', '6', '7', '8'], 1, 'В слове «ПАМЯТЬ» шесть букв.'),
  ],
  'words': [
    _Question('Какое слово ближе всего по значению к слову «смелый»?', ['Отважный', 'Тихий', 'Медленный', 'Сонный'], 0, '«Отважный» — синоним слова «смелый».'),
    _Question('Найди антоним слова «расширять».', ['Увеличивать', 'Сужать', 'Открывать', 'Продлевать'], 1, 'Антоним «расширять» — «сужать».'),
    _Question('Какое слово можно составить из букв «Л О С Т»?', ['Стол', 'Слот', 'Толс', 'Лост'], 0, 'Из этих букв получается слово «стол».'),
  ],
  'math': [
    _Question('Сколько будет 15 × 6?', ['80', '85', '90', '95'], 2, '15 × 6 = 90.'),
    _Question('Чему равна четверть от 100?', ['20', '25', '30', '40'], 1, '100 ÷ 4 = 25.'),
    _Question('Если x + 9 = 17, чему равен x?', ['6', '7', '8', '9'], 2, '17 − 9 = 8.'),
  ],
  'trivia': [
    _Question('Какая планета известна как Красная планета?', ['Венера', 'Марс', 'Юпитер', 'Меркурий'], 1, 'Красноватый оттенок Марса связан с оксидами железа.'),
    _Question('Какой океан самый большой на Земле?', ['Атлантический', 'Индийский', 'Тихий', 'Северный Ледовитый'], 2, 'Тихий океан — крупнейший океан планеты.'),
    _Question('Какой орган растения обычно поглощает воду из почвы?', ['Лист', 'Корень', 'Цветок', 'Плод'], 1, 'Основное поглощение воды происходит через корни.'),
  ],
  'attention': [
    _Question('Сколько букв «А» в слове «КАРАНДАШ»?', ['1', '2', '3', '4'], 2, 'В слове К-А-Р-А-Н-Д-А-Ш — три буквы А.'),
    _Question('Какая последовательность отличается: 8B3D / 8B3D / 8B8D / 8B3D?', ['Первая', 'Вторая', 'Третья', 'Четвёртая'], 2, 'В третьей последовательности вместо 3 стоит 8.'),
    _Question('Какое число встречается дважды: 5, 2, 9, 4, 2, 7?', ['5', '2', '9', '7'], 1, 'Число 2 встречается два раза.'),
  ],
  'creative': [
    _Question('Что лучше помогает придумать необычное применение обычному предмету?', ['Сразу выбрать один вариант', 'Придумать много идей', 'Отказаться от странных идей', 'Повторять первый ответ'], 1, 'Сначала полезно расширить список идей, а затем оценить их.'),
    _Question('Что лучше тренирует гибкость мышления?', ['Найти несколько решений одной задачи', 'Скопировать готовый ответ', 'Остановиться на первой идее', 'Не задавать вопросов'], 0, 'Поиск нескольких решений развивает гибкость мышления.'),
    _Question('Какой вопрос помогает посмотреть на проблему иначе?', ['А что если?', 'Почему я не могу?', 'Зачем пробовать?', 'Кто виноват?'], 0, 'Вопрос «а что если?» помогает рассмотреть альтернативные подходы.'),
  ],
  'languages': [
    _Question('Как переводится английское слово “curious”?', ['Любопытный', 'Уставший', 'Громкий', 'Осторожный'], 0, 'Curious означает «любопытный», «заинтересованный».'),
    _Question('Выбери перевод слова «достижение».', ['Challenge', 'Achievement', 'Knowledge', 'Journey'], 1, 'Achievement — достижение или успех.'),
    _Question('Какое слово означает “to improve”?', ['Ухудшать', 'Забывать', 'Улучшать', 'Сравнивать'], 2, 'To improve означает «улучшать» или «совершенствовать».'),
  ],
};

class _QuizScreen extends StatefulWidget {
  const _QuizScreen({required this.category, required this.round});
  final _PauseCategory category;
  final int round;

  @override
  State<_QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<_QuizScreen> {
  int index = 0;
  int score = 0;
  int? selected;
  bool answered = false;

  List<_Question> get questions => _bank[widget.category.id] ?? _bank['logic']!;
  bool get finished => index >= questions.length;

  void _answer(int value) {
    if (answered) return;
    setState(() {
      selected = value;
      answered = true;
      if (value == questions[index].correct) score++;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VirilColors.voidBlack,
    appBar: AppBar(title: Text(widget.category.title), backgroundColor: Colors.transparent),
    body: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 32), children: [
      if (finished) ...[
        GlassCard(padding: const EdgeInsets.all(22), child: Column(children: [
          Icon(Icons.emoji_events_rounded, color: widget.category.color, size: 48),
          const SizedBox(height: 12),
          const Text('Раунд завершён', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          Text(score.toString() + ' из ' + questions.length.toString() + ' правильных ответов', style: TextStyle(color: widget.category.color, fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(score == questions.length ? 'Отличный результат! Так держать.' : 'Хорошая тренировка. Попробуй ещё раз и улучши результат.', textAlign: TextAlign.center, style: const TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5)),
        ])),
        const SizedBox(height: 14),
        FilledButton(onPressed: () => Navigator.pop(context), style: FilledButton.styleFrom(backgroundColor: widget.category.color, foregroundColor: VirilColors.voidBlack, minimumSize: const Size.fromHeight(50)), child: const Text('Вернуться к заданиям', style: TextStyle(fontWeight: FontWeight.w900))),
      ] else ...[
        Row(children: [
          Expanded(child: Text('ВОПРОС ' + (index + 1).toString() + ' ИЗ ' + questions.length.toString(), style: const TextStyle(color: VirilColors.muted, fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w900))),
          Text('Счёт: ' + score.toString(), style: TextStyle(color: widget.category.color, fontSize: 11, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 9),
        ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: (index + (answered ? 1 : 0)) / questions.length, minHeight: 5, backgroundColor: Colors.white.withValues(alpha: .08), valueColor: AlwaysStoppedAnimation(widget.category.color))),
        const SizedBox(height: 18),
        GlassCard(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(['БЫСТРЫЙ РАУНД', 'ПРОВЕРЬ СЕБЯ', 'СЕРИЯ ЗАДАНИЙ', 'ИСПЫТАНИЕ'][widget.round], style: TextStyle(color: widget.category.color, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Text(questions[index].prompt, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, height: 1.35)),
        ])),
        const SizedBox(height: 12),
        for (var i = 0; i < questions[index].answers.length; i++)
          Padding(padding: const EdgeInsets.only(bottom: 9), child: _AnswerTile(text: questions[index].answers[i], selected: selected == i, correct: answered && i == questions[index].correct, wrong: answered && selected == i && i != questions[index].correct, color: widget.category.color, onTap: () => _answer(i))),
        if (answered) ...[
          GlassCard(padding: const EdgeInsets.all(13), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(selected == questions[index].correct ? Icons.check_circle_rounded : Icons.info_rounded, color: selected == questions[index].correct ? const Color(0xFF67C995) : widget.category.color, size: 19),
            const SizedBox(width: 9),
            Expanded(child: Text(questions[index].explanation, style: const TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5))),
          ])),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => setState(() { index++; selected = null; answered = false; }), style: FilledButton.styleFrom(backgroundColor: widget.category.color, foregroundColor: VirilColors.voidBlack, minimumSize: const Size.fromHeight(50)), child: Text(index + 1 == questions.length ? 'Завершить' : 'Следующий вопрос', style: const TextStyle(fontWeight: FontWeight.w900))),
        ],
      ],
    ]),
  );
}

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({required this.text, required this.selected, required this.correct, required this.wrong, required this.color, required this.onTap});
  final String text;
  final bool selected, correct, wrong;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = correct ? const Color(0xFF67C995) : wrong ? const Color(0xFFE47777) : selected ? color : VirilColors.line;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        decoration: BoxDecoration(color: correct ? const Color(0xFF173326) : wrong ? const Color(0xFF351D22) : const Color(0xFF171E29), borderRadius: BorderRadius.circular(15), border: Border.all(color: border.withValues(alpha: .75))),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
          if (correct) const Icon(Icons.check_circle_rounded, color: Color(0xFF67C995), size: 19),
          if (wrong) const Icon(Icons.cancel_rounded, color: Color(0xFFE47777), size: 19),
        ]),
      ),
    );
  }
}
