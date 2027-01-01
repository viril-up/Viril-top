import 'dart:convert';
import '../../core/localization/viril_localizations.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/viril_colors.dart';
import '../../core/widgets/glass_card.dart';

class PersonalDictionaryScreen extends StatefulWidget {
  const PersonalDictionaryScreen({super.key});

  @override
  State<PersonalDictionaryScreen> createState() => _PersonalDictionaryScreenState();
}

class _PersonalDictionaryScreenState extends State<PersonalDictionaryScreen> {
  static const _storageKey = 'viril.personal_dictionary.v1';
  List<_DictionaryWord> _words = [];
  bool _loading = true;
  String _search = '';
  String _reviewKind = 'native';
  static const _studyLanguages = ['Английский', 'Русский', 'Китайский', 'Французский', 'Немецкий', 'Испанский', 'Итальянский', 'Турецкий', 'Фарси', 'Корейский', 'Японский'];

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  Future<void> _loadWords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final decoded = raw == null ? <dynamic>[] : jsonDecode(raw) as List<dynamic>;
    if (!mounted) return;
    setState(() {
      _words = decoded
          .whereType<Map<String, dynamic>>()
          .map(_DictionaryWord.fromJson)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _loading = false;
    });
  }

  Future<void> _saveWords() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_words.map((word) => word.toJson()).toList()),
    );
  }

  Future<void> _addWord() async {
    final result = await showDialog<_DictionaryWord>(
      context: context,
      builder: (_) => const _WordEditorDialog(),
    );
    if (result == null) return;
    setState(() => _words.insert(0, result));
    await _saveWords();
  }

  Future<void> _editWord(_DictionaryWord word) async {
    final result = await showDialog<_DictionaryWord>(
      context: context,
      builder: (_) => _WordEditorDialog(word: word),
    );
    if (result == null) return;
    setState(() {
      final index = _words.indexWhere((item) => item.id == word.id);
      if (index >= 0) _words[index] = result;
    });
    await _saveWords();
  }

  Future<void> _deleteWord(_DictionaryWord word) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VirilColors.stone,
        title: Text(context.tr('Удалить слово?')),
        content: Text('«' + word.word + '» будет удалено из твоего словаря.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(context.tr('Отмена'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: VirilColors.lava),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.tr('Удалить')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _words.removeWhere((item) => item.id == word.id));
    await _saveWords();
  }

  Future<void> _review(_DictionaryWord word, {required bool remembered}) async {
    final index = _words.indexWhere((item) => item.id == word.id);
    if (index < 0) return;
    final now = DateTime.now();
    setState(() {
      _words[index] = word.copyWith(
        reviewCount: word.reviewCount + (remembered ? 1 : 0),
        lastReviewedAt: now,
        nextReviewAt: now.add(Duration(days: remembered ? 3 : 1)),
      );
    });
    await _saveWords();
  }

  void _openWord(_DictionaryWord word) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _WordDetailScreen(
        word: word,
        onEdit: () => _editWord(word),
        onDelete: () => _deleteWord(word),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dueWords = _words.where((word) => !word.nextReviewAt.isAfter(now)).toList();
    final visibleWords = _words.where((word) {
      final query = _search.trim().toLowerCase();
      return query.isEmpty ||
          word.word.toLowerCase().contains(query) ||
          word.meaning.toLowerCase().contains(query) ||
          word.category.toLowerCase().contains(query);
    }).toList();

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: VirilColors.voidBlack,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(context.tr('Мой словарь'), style: TextStyle(fontWeight: FontWeight.w900)),
          actions: [
            IconButton(
              tooltip: context.tr('Добавить слово'),
              onPressed: _addWord,
              icon: const Icon(Icons.add_circle_outline_rounded, color: VirilColors.gold, size: 27),
            ),
            const SizedBox(width: 6),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelPadding: EdgeInsets.symmetric(horizontal: 13),
            labelColor: VirilColors.gold,
            unselectedLabelColor: VirilColors.muted,
            indicatorColor: VirilColors.gold,
            tabs: [
              Tab(text: 'Словарный запас'),
              Tab(text: 'Иностранный язык'),
              Tab(text: 'Повторение'),
              Tab(text: 'Статистика'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: VirilColors.gold))
            : TabBarView(
                children: [
                  _myWordsTab(visibleWords.where((word) => word.kind != 'foreign').toList()),
                  _foreignWordsTab(visibleWords.where((word) => word.kind == 'foreign').toList()),
                  _reviewTab(dueWords),
                  _statisticsTab(),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addWord,
          backgroundColor: VirilColors.gold,
          foregroundColor: VirilColors.voidBlack,
          icon: const Icon(Icons.add_rounded),
          label: Text(context.tr('Добавить слово'), style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }

  Widget _myWordsTab(List<_DictionaryWord> words) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
    children: [
      TextField(
        onChanged: (value) => setState(() => _search = value),
        decoration: InputDecoration(
          hintText: context.tr('Найти слово или значение'),
          prefixIcon: Icon(Icons.search_rounded),
        ),
      ),
      const SizedBox(height: 12),
      if (_words.isEmpty)
        _EmptyDictionaryState(
          icon: Icons.menu_book_rounded,
          title: context.tr('Твой словарь пока пуст'),
          subtitle: context.tr('Добавляй новые, редкие и интересные слова. Значения и примеры ты записываешь сам.'),
        )
      else if (words.isEmpty)
        _EmptyDictionaryState(
          icon: Icons.search_off_rounded,
          title: context.tr('Ничего не найдено'),
          subtitle: context.tr('Попробуй изменить поисковый запрос.'),
        )
      else ...[
        Text(context.tr('СОХРАНЁННЫЕ СЛОВА') + ' · ' + words.length.toString(),
          style: const TextStyle(color: VirilColors.muted, fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        for (final word in words)
          _WordListTile(word: word, onTap: () => _openWord(word)),
      ],
    ],
  );

  Widget _foreignWordsTab(List<_DictionaryWord> words) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
    children: [
      Text(context.tr('ИНОСТРАННЫЕ СЛОВА'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      if (words.isEmpty)
        _EmptyDictionaryState(icon: Icons.translate_rounded, title: context.tr('Иностранных слов пока нет'), subtitle: context.tr('Добавляй слова через «Новые слова» или кнопку добавления и выбирай язык.'))
      else
        for (final language in _studyLanguages) ...[
          if (words.any((word) => word.language == language)) ...[
            Padding(padding: const EdgeInsets.only(top: 10, bottom: 7), child: Text(language.toUpperCase(), style: const TextStyle(color: VirilColors.ice, fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w900))),
            for (final word in words.where((item) => item.language == language)) _WordListTile(word: word, onTap: () => _openWord(word)),
          ],
        ],
    ],
  );

  Widget _reviewTab(List<_DictionaryWord> dueWords) {
    final selectedWords = dueWords.where((word) =>
      _reviewKind == 'foreign' ? word.kind == 'foreign' : word.kind != 'foreign'
    ).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
      children: [
        Text(context.tr('ВРЕМЯ ОСВЕЖИТЬ ПАМЯТЬ'),
          style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(context.tr('Выбери, какие слова повторять. Два типа слов остаются раздельными.'),
          style: TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ChoiceChip(
            label: Text(context.tr('Словарный запас')),
            selected: _reviewKind == 'native',
            onSelected: (_) => setState(() => _reviewKind = 'native'),
          ),
          ChoiceChip(
            label: Text(context.tr('Иностранный язык')),
            selected: _reviewKind == 'foreign',
            onSelected: (_) => setState(() => _reviewKind = 'foreign'),
          ),
        ]),
        const SizedBox(height: 14),
        if (selectedWords.isEmpty)
          _EmptyDictionaryState(
            icon: Icons.check_circle_outline_rounded,
            title: _reviewKind == 'foreign' ? 'Нет иностранных слов для повторения' : 'Нет слов для повторения',
            subtitle: _reviewKind == 'foreign'
              ? 'Добавь иностранные слова — они появятся здесь отдельно.'
              : 'Добавь слова в словарный запас — они появятся здесь отдельно.',
          )
        else
          for (final word in selectedWords)
            _ReviewWordCard(
              word: word,
              onRemembered: () => _review(word, remembered: true),
              onLater: () => _review(word, remembered: false),
              onOpen: () => _openWord(word),
            ),
      ],
    );
  }

  Widget _statisticsTab() {
    final now = DateTime.now();
    final weekStart = now.subtract(const Duration(days: 7));
    final addedThisWeek = _words.where((word) => word.createdAt.isAfter(weekStart)).length;
    final reviewed = _words.where((word) => word.reviewCount > 0).length;
    final due = _words.where((word) => !word.nextReviewAt.isAfter(now)).length;
    final categories = _words
        .map((word) => word.category.trim())
        .where((category) => category.isNotEmpty)
        .toSet()
        .length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
      children: [
        Text(context.tr('ТВОЙ СЛОВАРНЫЙ ЗАПАС'),
          style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _StatCard(value: _words.length.toString(), label: 'ВСЕГО СЛОВ', icon: Icons.menu_book_rounded)),
          const SizedBox(width: 8),
          Expanded(child: _StatCard(value: addedThisWeek.toString(), label: 'ЗА 7 ДНЕЙ', icon: Icons.trending_up_rounded)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _StatCard(value: reviewed.toString(), label: 'ПОВТОРЯЛИСЬ', icon: Icons.refresh_rounded)),
          const SizedBox(width: 8),
          Expanded(child: _StatCard(value: due.toString(), label: 'К ПОВТОРЕНИЮ', icon: Icons.schedule_rounded)),
        ]),
        const SizedBox(height: 8),
        _StatCard(value: categories.toString(), label: 'ТЕМАТИЧЕСКИХ КАТЕГОРИЙ', icon: Icons.category_rounded, wide: true),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('ТВОЯ СИСТЕМА ЗНАНИЙ'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            Text(
              _words.isEmpty
                  ? 'Добавь первое слово — здесь начнёт собираться история твоего словарного запаса.'
                  : 'Каждое сохранённое слово — это новое понятие, которое ты сможешь осмыслить, повторить и использовать в речи.',
              style: const TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5),
            ),
          ]),
        ),
      ],
    );
  }
}

class _DictionaryWord {
  const _DictionaryWord({
    required this.id,
    required this.word,
    required this.meaning,
    required this.example,
    required this.notes,
    required this.category,
    this.kind = 'native',
    this.language = '',
    required this.createdAt,
    required this.reviewCount,
    required this.nextReviewAt,
    this.lastReviewedAt,
  });

  final String id;
  final String word;
  final String meaning;
  final String example;
  final String notes;
  final String category;
  final String kind;
  final String language;
  final DateTime createdAt;
  final int reviewCount;
  final DateTime nextReviewAt;
  final DateTime? lastReviewedAt;

  factory _DictionaryWord.fromJson(Map<String, dynamic> json) => _DictionaryWord(
    id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
    word: json['word'] as String? ?? '',
    meaning: json['meaning'] as String? ?? '',
    example: json['example'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
    category: json['category'] as String? ?? '',
    kind: json['kind'] as String? ?? 'native',
    language: json['language'] as String? ?? '',
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    reviewCount: json['reviewCount'] as int? ?? 0,
    nextReviewAt: DateTime.tryParse(json['nextReviewAt'] as String? ?? '') ?? DateTime.now(),
    lastReviewedAt: DateTime.tryParse(json['lastReviewedAt'] as String? ?? ''),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'word': word,
    'meaning': meaning,
    'example': example,
    'notes': notes,
    'category': category,
    'kind': kind,
    'language': language,
    'createdAt': createdAt.toIso8601String(),
    'reviewCount': reviewCount,
    'nextReviewAt': nextReviewAt.toIso8601String(),
    'lastReviewedAt': lastReviewedAt?.toIso8601String(),
  };

  _DictionaryWord copyWith({
    int? reviewCount,
    DateTime? lastReviewedAt,
    DateTime? nextReviewAt,
  }) => _DictionaryWord(
    id: id,
    word: word,
    meaning: meaning,
    example: example,
    notes: notes,
    category: category,
    kind: kind,
    language: language,
    createdAt: createdAt,
    reviewCount: reviewCount ?? this.reviewCount,
    lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
    nextReviewAt: nextReviewAt ?? this.nextReviewAt,
  );
}

class _WordEditorDialog extends StatefulWidget {
  const _WordEditorDialog({this.word});
  final _DictionaryWord? word;

  @override
  State<_WordEditorDialog> createState() => _WordEditorDialogState();
}

class _WordEditorDialogState extends State<_WordEditorDialog> {
  static const _studyLanguages = ['Английский', 'Русский', 'Китайский', 'Французский', 'Немецкий', 'Испанский', 'Итальянский', 'Турецкий', 'Фарси', 'Корейский', 'Японский'];
  late final TextEditingController _word;
  late final TextEditingController _meaning;
  late final TextEditingController _example;
  late final TextEditingController _notes;
  late final TextEditingController _category;
  String _kind = 'native';
  String _language = 'Английский';

  @override
  void initState() {
    super.initState();
    final item = widget.word;
    _word = TextEditingController(text: item?.word ?? '');
    _meaning = TextEditingController(text: item?.meaning ?? '');
    _example = TextEditingController(text: item?.example ?? '');
    _notes = TextEditingController(text: item?.notes ?? '');
    _category = TextEditingController(text: item?.category ?? '');
    _kind = item?.kind ?? 'native';
    _language = item?.language.isNotEmpty == true ? item!.language : 'Английский';
  }

  @override
  void dispose() {
    _word.dispose();
    _meaning.dispose();
    _example.dispose();
    _notes.dispose();
    _category.dispose();
    super.dispose();
  }

  void _submit() {
    if (_word.text.trim().isEmpty || _meaning.text.trim().isEmpty) return;
    final old = widget.word;
    final now = DateTime.now();
    Navigator.pop(context, _DictionaryWord(
      id: old?.id ?? now.microsecondsSinceEpoch.toString(),
      word: _word.text.trim(),
      meaning: _meaning.text.trim(),
      example: _example.text.trim(),
      notes: _notes.text.trim(),
      category: _category.text.trim(),
      kind: _kind,
      language: _kind == 'foreign' ? _language : '',
      createdAt: old?.createdAt ?? now,
      reviewCount: old?.reviewCount ?? 0,
      nextReviewAt: old?.nextReviewAt ?? now,
      lastReviewedAt: old?.lastReviewedAt,
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: VirilColors.stone,
    title: Text(context.tr(widget.word == null ? 'Новое слово' : 'Редактировать слово')),
    content: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Wrap(spacing: 8, children: [
          ChoiceChip(label: Text(context.tr('Обычное слово')), selected: _kind == 'native', onSelected: (_) => setState(() => _kind = 'native')),
          ChoiceChip(label: Text(context.tr('Иностранный язык')), selected: _kind == 'foreign', onSelected: (_) => setState(() => _kind = 'foreign')),
        ]),
        if (_kind == 'foreign') ...[
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(value: _language, decoration: InputDecoration(labelText: context.tr('Язык')),
            items: _studyLanguages.map((language) => DropdownMenuItem(value: language, child: Text(language))).toList(),
            onChanged: (value) => setState(() => _language = value ?? 'Английский')),
        ],
        const SizedBox(height: 10),
        TextField(controller: _word, autofocus: true, textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: context.tr('Слово или выражение *'), hintText: context.tr('Например: целеустремлённость'))),
        const SizedBox(height: 10),
        TextField(controller: _meaning, minLines: 2, maxLines: 5,
          decoration: InputDecoration(labelText: context.tr('Твоё значение *'), hintText: context.tr('Объясни своими словами, что это означает'))),
        const SizedBox(height: 10),
        TextField(controller: _example, minLines: 2, maxLines: 4,
          decoration: InputDecoration(labelText: context.tr('Пример использования'), hintText: context.tr('Составь своё предложение'))),
        const SizedBox(height: 10),
        TextField(controller: _category,
          decoration: InputDecoration(labelText: context.tr('Тема или категория'), hintText: context.tr('Например: характер, наука, общение'))),
        const SizedBox(height: 10),
        TextField(controller: _notes, minLines: 2, maxLines: 4,
          decoration: InputDecoration(labelText: context.tr('Личные заметки'), hintText: context.tr('Ассоциации, оттенки смысла, где встретил слово'))),
        const SizedBox(height: 7),
        Text(context.tr('* Обязательные поля. Все определения и примеры ты записываешь самостоятельно.'),
          style: TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.4)),
      ]),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Отмена'))),
      FilledButton(onPressed: _submit, child: Text(context.tr('Сохранить'))),
    ],
  );
}

class _WordDetailScreen extends StatelessWidget {
  const _WordDetailScreen({required this.word, required this.onEdit, required this.onDelete});
  final _DictionaryWord word;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VirilColors.voidBlack,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: Text(context.tr('Карточка слова')),
      actions: [
        IconButton(tooltip: context.tr('Редактировать'), onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
        IconButton(tooltip: context.tr('Удалить'), onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded, color: VirilColors.lava)),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
      children: [
        GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (word.category.isNotEmpty) ...[
            Text(word.category.toUpperCase(), style: const TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
          ],
          Text(word.word, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 17),
          Text(context.tr('ЗНАЧЕНИЕ'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          SelectableText(word.meaning, style: const TextStyle(fontSize: 15, height: 1.6)),
          if (word.example.isNotEmpty) ...[
            const Divider(color: VirilColors.line, height: 28),
            Text(context.tr('ПРИМЕР ИСПОЛЬЗОВАНИЯ'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            SelectableText(word.example, style: const TextStyle(fontSize: 13, height: 1.6, fontStyle: FontStyle.italic)),
          ],
          if (word.notes.isNotEmpty) ...[
            const Divider(color: VirilColors.line, height: 28),
            Text(context.tr('ЛИЧНЫЕ ЗАМЕТКИ'), style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            SelectableText(word.notes, style: const TextStyle(fontSize: 13, height: 1.6)),
          ],
        ])),
        const SizedBox(height: 12),
        GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('ИСТОРИЯ ПОВТОРЕНИЯ'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(context.tr('Повторений с отметкой «Помню»: ') + word.reviewCount.toString(),
            style: const TextStyle(color: VirilColors.muted, fontSize: 11)),
          const SizedBox(height: 4),
          Text(context.tr('Добавлено: ') + _dateLabel(word.createdAt),
            style: const TextStyle(color: VirilColors.muted, fontSize: 11)),
        ])),
      ],
    ),
  );
}

class _WordListTile extends StatelessWidget {
  const _WordListTile({required this.word, required this.onTap});
  final _DictionaryWord word;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: VirilColors.stone,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: VirilColors.line)),
          child: Row(children: [
            Container(width: 38, height: 38,
              decoration: BoxDecoration(color: VirilColors.gold.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.bookmark_outline_rounded, color: VirilColors.gold, size: 19)),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(word.word, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(word.kind == 'foreign' ? word.language : 'Добавлено · ' + _dateLabel(word.createdAt), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.35)),
              if (word.category.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(word.category, style: const TextStyle(color: VirilColors.gold, fontSize: 9)),
              ],
            ])),
            const SizedBox(width: 5),
            const Icon(Icons.chevron_right_rounded, color: VirilColors.muted),
          ]),
        ),
      ),
    ),
  );
}

class _ReviewWordCard extends StatefulWidget {
  const _ReviewWordCard({required this.word, required this.onRemembered, required this.onLater, required this.onOpen});
  final _DictionaryWord word;
  final VoidCallback onRemembered;
  final VoidCallback onLater;
  final VoidCallback onOpen;

  @override
  State<_ReviewWordCard> createState() => _ReviewWordCardState();
}

class _ReviewWordCardState extends State<_ReviewWordCard> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) => GlassCard(
    margin: const EdgeInsets.only(bottom: 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.word.word, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
      const SizedBox(height: 10),
      if (_revealed)
        Text(widget.word.meaning, style: const TextStyle(fontSize: 13, height: 1.5))
      else
        TextButton.icon(
          onPressed: () => setState(() => _revealed = true),
          icon: const Icon(Icons.visibility_outlined, size: 17),
          label: Text(context.tr('Показать моё значение')),
        ),
      if (_revealed) ...[
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: widget.onLater, child: Text(context.tr('Повторить завтра')))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton(onPressed: widget.onRemembered, child: Text(context.tr('Помню')))),
        ]),
      ],
      Align(alignment: Alignment.centerRight, child: TextButton(
        onPressed: widget.onOpen,
        child: Text(context.tr('Открыть карточку')),
      )),
    ]),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label, required this.icon, this.wide = false});
  final String value;
  final String label;
  final IconData icon;
  final bool wide;

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Row(children: [
      Icon(icon, color: VirilColors.gold, size: 21),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: VirilColors.ice)),
        Text(context.tr(label), style: const TextStyle(color: VirilColors.muted, fontSize: 8, letterSpacing: .7, fontWeight: FontWeight.w800)),
      ])),
    ]),
  );
}

class _EmptyDictionaryState extends StatelessWidget {
  _EmptyDictionaryState({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(children: [
        Icon(icon, color: VirilColors.gold, size: 34),
        const SizedBox(height: 10),
        Text(context.tr(title), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        Text(context.tr(subtitle), textAlign: TextAlign.center, style: const TextStyle(color: VirilColors.muted, fontSize: 11, height: 1.5)),
      ]),
    ),
  );
}

String _dateLabel(DateTime date) =>
    date.day.toString().padLeft(2, '0') + '.' +
    date.month.toString().padLeft(2, '0') + '.' +
    date.year.toString();
