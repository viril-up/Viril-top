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

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VirilColors.voidBlack,
    appBar: AppBar(title: Text(category.title), backgroundColor: Colors.transparent),
    body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(21),
          gradient: LinearGradient(colors: [
            category.color.withValues(alpha: .2),
            const Color(0xFF151B25),
            const Color(0xFF0E131B),
          ]),
          border: Border.all(color: category.color.withValues(alpha: .25)),
        ),
        child: Row(children: [
          Icon(category.icon, color: category.color, size: 32),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(category.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            const Text(
              'Одно основное испытание повышенной сложности. Задания работают офлайн.',
              style: TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.4),
            ),
          ])),
        ]),
      ),
      const SizedBox(height: 18),
      const Text('ИГРА', style: TextStyle(
        color: VirilColors.muted, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900,
      )),
      const SizedBox(height: 10),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 1,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 11,
          mainAxisSpacing: 11,
          childAspectRatio: .98,
        ),
        itemBuilder: (context, index) => _SquareTile(
          title: 'Испытание',
          subtitle: '5 сложных вопросов на мышление и знания',
          icon: Icons.workspace_premium_rounded,
          color: category.color,
          footer: 'ИГРАТЬ',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => _QuizScreen(category: category, round: 0)),
          ),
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
    _Question('В комнате находятся 3 выключателя, а за закрытой дверью — 3 лампы. В комнату с лампами можно войти только один раз. Как определить, какой выключатель к какой лампе относится?', ['Включить все три и сразу войти', 'Включить первый на несколько минут, выключить его, включить второй и войти', 'По очереди быстро щёлкать выключателями', 'Это невозможно'], 1, 'Первая лампа будет выключена, но тёплая; вторая — включена; третья — выключена и холодная. Так можно различить все три.'),
    _Question('Продолжи последовательность: 1, 2, 6, 15, 31, ...', ['46', '52', '56', '62'], 2, 'Разности равны 1, 4, 9, 16 — это квадраты 1², 2², 3², 4². Следующая разность 25, поэтому 31 + 25 = 56.'),
    _Question('Все зарины — мевы. Ни одна мева не является талом. Какой вывод обязателен?', ['Некоторые зарины — талы', 'Ни одна зарина не является талом', 'Все талы — зарины', 'Нельзя сделать вывод'], 1, 'Если множество зарин полностью входит в множество мев, а мевы не пересекаются с талами, зарин среди талов тоже нет.'),
    _Question('Есть 8 одинаковых на вид шаров, один из них тяжелее. Какое минимальное число взвешиваний на чашечных весах гарантированно найдёт его?', ['1', '2', '3', '4'], 1, 'За первое взвешивание сравниваем группы 3 и 3. Если равны — тяжёлый среди двух оставшихся; если нет — среди трёх на тяжёлой чаше. Второго взвешивания достаточно.'),
    _Question('Если утверждение «если идёт дождь, улица мокрая» истинно, а улица мокрая, что можно заключить о дожде?', ['Дождь точно идёт', 'Дождя точно нет', 'Дождь мог идти, но это не доказано', 'Улица мокрая только из-за дождя'], 2, 'Мокрая улица могла появиться по другой причине. Следствие не доказывает исходное условие.'),
  ],
  'memory': [
    _Question('Запомни ряд: 8 – 3 – 1 – 9 – 4 – 2 – 7. Какое число стояло непосредственно перед числом 4?', ['1', '9', '2', '7'], 1, 'В исходном ряду перед 4 стояло 9. Старайся группировать элементы, а не повторять их механически.'),
    _Question('В ряду букв А – Г – В – Е – Д – З – Ж какая буква должна идти следующей, если чередуются две последовательности алфавита?', ['И', 'К', 'Л', 'М'], 0, 'На нечётных позициях: А, В, Д, Ж — шаги возрастают; на чётных: Г, Е, З. Следующая позиция продолжает первую последовательность — И.'),
    _Question('Прочитай один раз: «медь, сосна, янтарь, гранит, клён, кварц». Какое из слов обозначает металл?', ['Сосна', 'Янтарь', 'Медь', 'Гранит'], 2, 'Медь — металл. Остальные слова обозначают дерево или минералы/горные породы.'),
    _Question('Какое число было вторым справа в последовательности 6 – 2 – 8 – 5 – 1 – 9 – 3?', ['1', '9', '5', '3'], 1, 'Второе справа — 9. Полезно удерживать направление ряда, чтобы не перепутать позиции.'),
    _Question('В списке «север, запад, восток, юг, северо-восток» какое направление было третьим?', ['Запад', 'Восток', 'Юг', 'Северо-восток'], 1, 'Третьим элементом списка было направление «восток».'),
  ],
  'words': [
    _Question('Какое слово является палиндромом и при этом обозначает музыкальный инструмент?', ['Казак', 'Топот', 'Радар', 'Шалаш'], 0, '«Казак» читается одинаково слева направо и справа налево; это также название музыкального инструмента? Нет — здесь ловушка: ни один вариант не является инструментом. Выбери вариант с корректным условием.', 0, 'В условии заложена проверка внимательности: среди вариантов нет музыкального инструмента.'),
    _Question('Выбери слово, в котором приставка обозначает движение через что-либо:', ['Прибрежный', 'Переход', 'Подводный', 'Беззвучный'], 1, 'В слове «переход» приставка пере- передаёт значение перемещения через/с одного места на другое.'),
    _Question('Какое из слов имеет значение, противоположное слову «прагматичный» в контексте подхода к решению?', ['Практичный', 'Рациональный', 'Идеалистичный', 'Расчётливый'], 2, 'Идеалистичный подход опирается на идеалы и принципы, а не прежде всего на практическую пользу.'),
    _Question('Какое слово образовано сложением двух основ?', ['Лесник', 'Пароход', 'Подоконник', 'Переписать'], 1, '«Пароход» образовано соединением основ «пар» и «ход».'),
    _Question('В каком варианте все слова — паронимы, то есть близкие по звучанию, но разные по значению?', ['Адресат — адресант', 'Смелый — храбрый', 'Высокий — низкий', 'Дом — здание'], 0, 'Адресат — получатель, адресант — отправитель. Их часто путают из-за сходного звучания.'),
  ],
  'math': [
    _Question('Число увеличили на 20%, а затем уменьшили на 20%. На сколько процентов итог отличается от исходного?', ['Не отличается', 'На 4% меньше', 'На 4% больше', 'На 2% меньше'], 1, 'Например, 100 → 120 → 96. Итог на 4% меньше исходного.'),
    _Question('Два принтера печатают две страницы за две минуты. За сколько минут четыре таких принтера напечатают 20 страниц?', ['5', '10', '20', '40'], 1, 'Один принтер печатает страницу за 2 минуты. Четыре принтера вместе печатают 2 страницы в минуту, значит 20 страниц — за 10 минут.'),
    _Question('Реши уравнение: 3(2x − 1) = 4x + 9.', ['4', '5', '6', '7'], 2, '6x − 3 = 4x + 9; 2x = 12; x = 6.'),
    _Question('В коробке 5 красных, 4 синих и 3 зелёных шара. Какова вероятность достать НЕ синий шар?', ['1/3', '2/3', '3/4', '5/12'], 1, 'Несиних шаров 8 из 12: 8/12 = 2/3.'),
    _Question('Среднее арифметическое пяти чисел равно 18. Одно число 30 убрали. Чему равно среднее оставшихся четырёх?', ['12', '15', '16', '18'], 2, 'Сумма пяти чисел 90. После удаления 30 остаётся 60; 60 / 4 = 15. Исправление: правильный вариант — 15.', 1, 'Сумма пяти чисел 90. После удаления 30 остаётся 60; 60 / 4 = 15.'),
  ],
  'trivia': [
    _Question('Какой процесс в клетках непосредственно использует кислород для высвобождения энергии из питательных веществ?', ['Фотосинтез', 'Клеточное дыхание', 'Осмос', 'Транскрипция'], 1, 'Клеточное дыхание использует кислород для эффективного получения энергии в форме АТФ.'),
    _Question('Какой пролив соединяет Чёрное море с Мраморным?', ['Босфор', 'Дарданеллы', 'Гибралтар', 'Керченский'], 0, 'Босфор соединяет Чёрное море с Мраморным; далее путь к Эгейскому морю проходит через Дарданеллы.'),
    _Question('Какой элемент имеет химический символ W?', ['Вольфрам', 'Ванадий', 'Висмут', 'Иридий'], 0, 'Символ W происходит от названия wolfram.'),
    _Question('Как называется граница, на которой встречаются две тектонические плиты, удаляясь друг от друга?', ['Конвергентная', 'Трансформная', 'Дивергентная', 'Субдукционная'], 2, 'На дивергентной границе плиты расходятся, и часто формируется новая океаническая кора.'),
    _Question('Кто сформулировал три закона движения, ставшие основой классической механики?', ['Галилей', 'Ньютон', 'Кеплер', 'Максвелл'], 1, 'Три закона движения сформулировал Исаак Ньютон.'),
  ],
  'attention': [
    _Question('Найди точное отличие: Q7B-4D9 / Q7B-4D9 / Q7B-4O9 / Q7B-4D9.', ['В первом блоке', 'Во втором блоке', 'В третьем блоке', 'В четвёртом блоке'], 2, 'В третьем блоке символ D заменён на O.'),
    _Question('Сколько раз цифра 3 встречается в записи чисел от 1 до  treinta?', ['10', '11', '12', '13'], 1, 'В числах от 1 до 30 цифра 3 встречается в 3, 13, 23 и десять раз в десятках? Всего 4. Пересчитай: правильный ответ 4.', 0, 'Цифра 3 встречается в числах 3, 13, 23 и во всех числах 30–30 — всего 4 раза.'),
    _Question('В слове «ЭЛЕКТРИФИКАЦИЯ» сколько букв «И»?', ['2', '3', '4', '5'], 2, 'Буква «И» встречается четыре раза: ЭЛЕКТР-И-Ф-И-К-А-Ц-И-Я? Точное написание содержит три буквы И.', 1, 'В слове «ЭЛЕКТРИФИКАЦИЯ» три буквы «И».'),
    _Question('Какой фрагмент отличается от остальных?', ['AB8D2F', 'AB8D2F', 'AB8O2F', 'AB8D2F'], 2, 'В третьем фрагменте вместо D стоит O.'),
    _Question('В последовательности 14, 41, 14, 14, 41, 14, 41 какое число встречается чаще?', ['14', '41', 'Одинаково', 'Нельзя определить'], 0, 'Число 14 встречается четыре раза, а 41 — три раза.'),
  ],
  'creative': [
    _Question('У тебя есть свеча, коробка кнопок и спички. Как использовать все предметы, чтобы закрепить свечу на стене и зажечь её?', ['Растопить воск и приклеить свечу', 'Использовать коробку как подставку, прикрепив её кнопками', 'Положить свечу на пол', 'Это задача без решения'], 1, 'Это вариант классической задачи на функциональную фиксированность: коробка может стать полкой, если отделить её от содержимого и закрепить кнопками.'),
    _Question('Какой приём помогает выйти из тупика, когда все решения кажутся похожими?', ['Ужесточить первое предположение', 'Сменить ограничения и посмотреть на задачу с другой роли', 'Отбросить все варианты без проверки', 'Повторять решение быстрее'], 1, 'Смена перспективы и пересмотр ограничений часто открывают новые классы решений.'),
    _Question('Нужно придумать 10 применений обычной скрепке. Какой подход лучше всего помогает получить разнообразные идеи?', ['Сразу оценивать каждую идею', 'Разделить идеи на категории: крепление, механика, искусство, быт', 'Записать десять одинаковых применений', 'Остановиться после первой необычной идеи'], 1, 'Категории задают разные направления поиска и снижают повторение одной и той же идеи.'),
    _Question('Какой вопрос сильнее всего проверяет скрытое допущение в задаче?', ['Как обычно делают?', 'Что должно быть истинным, чтобы это решение работало?', 'Кто предложил задачу?', 'Сколько времени осталось?'], 1, 'Проверка необходимых условий помогает обнаружить допущения, которые могли быть приняты без доказательств.'),
    _Question('Два человека предлагают противоположные решения. Какой следующий шаг наиболее продуктивен?', ['Выбрать мнение старшего', 'Сформулировать критерии и проверить оба решения на одном примере', 'Смешать оба решения без анализа', 'Отложить задачу навсегда'], 1, 'Общие критерии и проверка на одном сценарии позволяют сравнить идеи по существу.'),
  ],
  'languages': [
    _Question('Выбери предложение с грамматически корректным использованием Present Perfect:', ['I have seen this film yesterday.', 'I saw this film since Monday.', 'I have seen this film before.', 'I has seen this film before.'], 2, 'Present Perfect уместен для опыта без точного завершённого времени: “I have seen this film before.”'),
    _Question('Что означает английская конструкция “had been working” в предложении “She had been working for two hours before he arrived”?', ['Действие началось после его прихода', 'Длительное действие продолжалось до другого момента в прошлом', 'Действие происходит сейчас', 'Однократное действие в будущем'], 1, 'Past Perfect Continuous подчёркивает длительность действия до другого события в прошлом.'),
    _Question('Какой вариант точнее всего передаёт “не смотря на трудности” по-английски?', ['Because of the difficulties', 'Despite the difficulties', 'Instead the difficulties', 'Unless the difficulties'], 1, 'Despite означает «несмотря на» и употребляется перед существительным или герундием.'),
    _Question('Выбери правильную форму: “If I ___ more time, I would learn another language.”', ['have', 'had', 'will have', 'would have'], 1, 'Во втором типе условных предложений после if используется Past Simple: “If I had…”'),
    _Question('Какое слово ближе всего по смыслу к “meticulous”?', ['Careless', 'Precise and attentive to detail', 'Impatient', 'Uncertain'], 1, 'Meticulous означает очень тщательный, внимательный к деталям.'),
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
