import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/data/viril_store.dart';
import '../../core/theme/viril_colors.dart';
import '../../core/widgets/glass_card.dart';

class DiaryToolsCard extends StatelessWidget {
  const DiaryToolsCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _CompactHomeLauncher(
    title: 'Дневник',
    subtitle: '',
    icon: Icons.auto_stories_rounded,
    onTap: onTap,
  );
}

class _CompactHomeLauncher extends StatelessWidget {
  const _CompactHomeLauncher({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        radius: 14,
        child: SizedBox(
          height: 48,
          child: Row(children: [
          Icon(icon, color: VirilColors.ice, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              if (subtitle.isNotEmpty) Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: VirilColors.muted, fontSize: 8)),
            ],
          )),
          const Icon(Icons.chevron_right_rounded, color: VirilColors.muted, size: 17),
          ]),
        ),
      ),
    ),
  );
}

enum _DiarySection { thoughts, words, gratitude }

class DiaryToolsPage extends StatelessWidget {
  const DiaryToolsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Дневник')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        const Text('ЛИЧНОЕ ПРОСТРАНСТВО', style: TextStyle(
          color: VirilColors.gold, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
        const SizedBox(height: 7),
        const Text('Место для мыслей, открытий и благодарности',
          style: TextStyle(color: VirilColors.muted, fontSize: 12, height: 1.45)),
        const SizedBox(height: 18),
        _DiaryEntryCard(title: 'Дневник', subtitle: 'Мысли, заметки и голосовые записи',
          icon: Icons.menu_book_rounded, accent: VirilColors.ice,
          onTap: () => _open(context, _DiarySection.thoughts)),
        const SizedBox(height: 11),
        _DiaryEntryCard(title: 'Новые слова', subtitle: 'Сохраняй слово и его значение',
          icon: Icons.translate_rounded, accent: VirilColors.gold,
          onTap: () => _open(context, _DiarySection.words)),
        const SizedBox(height: 11),
        _DiaryEntryCard(title: 'Благодарность', subtitle: 'Замечай хорошее и сохраняй важное',
          icon: Icons.favorite_border_rounded, accent: VirilColors.violet,
          onTap: () => _open(context, _DiarySection.gratitude)),
      ],
    ),
  );

  void _open(BuildContext context, _DiarySection section) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _DiaryWorkspacePage(initialSection: section),
    ));
  }
}

class _DiaryEntryCard extends StatelessWidget {
  const _DiaryEntryCard({required this.title, required this.subtitle,
    required this.icon, required this.accent, required this.onTap});
  final String title, subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: GlassCard(
        radius: 18,
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(width: 48, height: 48,
            decoration: BoxDecoration(color: accent.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: accent.withValues(alpha: .32))),
            child: Icon(icon, color: accent, size: 24)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: VirilColors.muted, fontSize: 10)),
          ])),
          const Icon(Icons.arrow_forward_ios_rounded, color: VirilColors.muted, size: 15),
        ]),
      ),
    ),
  );
}

class _DiaryWorkspacePage extends StatefulWidget {
  const _DiaryWorkspacePage({required this.initialSection});
  final _DiarySection initialSection;

  @override
  State<_DiaryWorkspacePage> createState() => _DiaryWorkspacePageState();
}

class _DiaryWorkspacePageState extends State<_DiaryWorkspacePage> {
  static const _audioKey = 'viril.audio_entries.v1';
  final _textController = TextEditingController();
  final _journalSearchController = TextEditingController();
  bool _favoritesOnly = false;
  final _wordController = TextEditingController();
  final _meaningController = TextEditingController();
  String _wordKind = 'native';
  String _wordLanguage = 'Английский';
  List<Map<String, dynamic>> _savedWords = [];
  static const _dictionaryKey = 'viril.personal_dictionary.v1';
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  final List<Uint8List> _audioChunks = [];
  StreamSubscription<Uint8List>? _audioSubscription;
  List<Map<String, String>> _audioEntries = [];
  late _DiarySection _section;
  DateTime _selectedDate = DateTime.now();
  bool _recording = false;
  bool _playing = false;
  String? _playingEntryId;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    _loadAudioEntries();
    _loadSavedWords();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() { _playing = false; _playingEntryId = null; });
    });
  }

  Future<void> _loadSavedWords() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_dictionaryKey);
      if (raw != null) _savedWords = (jsonDecode(raw) as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      if (mounted) setState(() {});
    } catch (_) { _savedWords = []; }
  }

  Future<void> _loadAudioEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_audioKey);
    if (raw == null) return;
    try {
      final decoded = (jsonDecode(raw) as List).cast<Map>();
      _audioEntries = decoded.map((e) => Map<String, String>.from(e)).toList();
      if (mounted) setState(() {});
    } catch (_) {
      _audioEntries = [];
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  List<Map<String, String>> get _visibleTextEntries {
    final entries = _section == _DiarySection.gratitude
        ? VirilStore.instance.gratitudeEntries
        : VirilStore.instance.journalEntries;
    return entries.where((entry) {
      final date = DateTime.tryParse(entry['createdAt'] ?? '');
      return date != null && _dateKey(date) == _dateKey(_selectedDate);
    }).toList();
  }

  List<Map<String, String>> get _visibleAudioEntries => _audioEntries.where((entry) {
    final date = DateTime.tryParse(entry['createdAt'] ?? '');
    return date != null && _dateKey(date) == _dateKey(_selectedDate);
  }).toList();

  Future<void> _saveText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    if (_section == _DiarySection.words) {
      _showMessage('Для добавления слова заполни оба поля.');
      return;
    } else if (_section == _DiarySection.gratitude) {
      await VirilStore.instance.saveGratitude(text);
    } else {
      await VirilStore.instance.saveJournalEntry(text);
    }
    _textController.clear();
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Запись сохранена')),
      );
    }
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      await _audioSubscription?.cancel();
      _audioSubscription = null;
      await _recorder.stop();
      final pcm = BytesBuilder(copy: false);
      for (final chunk in _audioChunks) {
        pcm.add(chunk);
      }
      final wav = _wavBytes(pcm.takeBytes(), sampleRate: 44100, channels: 1);
      if (wav.length > 44) {
        final entry = <String, String>{
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'data': base64Encode(wav),
          'createdAt': DateTime.now().toIso8601String(),
        };
        _audioEntries.insert(0, entry);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_audioKey, jsonEncode(_audioEntries));
      }
      _audioChunks.clear();
      if (mounted) setState(() => _recording = false);
      return;
    }

    if (!await _recorder.hasPermission()) {
      if (mounted) _showMessage('Нет доступа к микрофону. Разреши приложению использовать микрофон в настройках браузера или устройства.');
      return;
    }
    try {
      _audioChunks.clear();
      final stream = await _recorder.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 44100,
        numChannels: 1,
      ));
      _audioSubscription = stream.listen(_audioChunks.add);
      if (mounted) setState(() => _recording = true);
    } catch (error) {
      if (mounted) _showMessage('Не удалось начать запись: $error');
    }
  }

  Uint8List _wavBytes(Uint8List pcm, {required int sampleRate, required int channels}) {
    final bytes = ByteData(44 + pcm.length);
    void writeText(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        bytes.setUint8(offset + i, value.codeUnitAt(i));
      }
    }
    writeText(0, 'RIFF');
    bytes.setUint32(4, 36 + pcm.length, Endian.little);
    writeText(8, 'WAVE');
    writeText(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, channels, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * channels * 2, Endian.little);
    bytes.setUint16(32, channels * 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeText(36, 'data');
    bytes.setUint32(40, pcm.length, Endian.little);
    bytes.buffer.asUint8List().setRange(44, 44 + pcm.length, pcm);
    return bytes.buffer.asUint8List();
  }

  Future<void> _playAudio(Map<String, String> entry) async {
    try {
      if (_playing && _playingEntryId == entry['id']) {
        await _player.stop();
        if (mounted) setState(() { _playing = false; _playingEntryId = null; });
        return;
      }
      if (_playing) await _player.stop();
      final bytes = base64Decode(entry['data'] ?? '');
      await _player.play(BytesSource(bytes));
      if (mounted) setState(() { _playing = true; _playingEntryId = entry['id']; });
    } catch (error) {
      _showMessage('Не удалось воспроизвести запись: $error');
    }
  }

  Future<void> _deleteAudioEntry(Map<String, String> entry) async {
    if (_playingEntryId == entry['id']) {
      await _player.stop();
      _playing = false;
      _playingEntryId = null;
    }
    _audioEntries.removeWhere((item) => item['id'] == entry['id']);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_audioKey, jsonEncode(_audioEntries));
    if (mounted) setState(() {});
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Выбери день для просмотра записей',
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  void _showInfo() {
    final details = switch (_section) {
      _DiarySection.thoughts => ('Дневник мыслей', 'Записывай идеи, переживания и выводы. Регулярные записи помогают лучше понимать себя, замечать повторяющиеся мысли и отслеживать личные изменения.'),
      _DiarySection.words => ('Новые слова', 'Быстро сохраняй незнакомые слова и собственные объяснения. Каждая запись автоматически появится в разделе «Мой словарь».'),
      _DiarySection.gratitude => ('Благодарность за всё', 'Отмечай то, за что благодарен сегодня. Это помогает замечать хорошие события и людей, которые поддерживают тебя.'),
    };
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: VirilColors.stone,
      title: Text(details.$1),
      content: Text(details.$2),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Понятно'))],
    ));
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _sectionName(_DiarySection section) => switch (section) {
    _DiarySection.thoughts => 'Дневник',
    _DiarySection.words => 'Новые слова',
    _DiarySection.gratitude => 'Благодарность',
  };

  @override
  void dispose() {
    _audioSubscription?.cancel();
    _recorder.dispose();
    _player.dispose();
    _textController.dispose();
    _wordController.dispose();
    _meaningController.dispose();
    _journalSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_sectionName(_section)),
      backgroundColor: Colors.transparent,
      elevation: 0,
      actions: _section == _DiarySection.thoughts ? [
        IconButton(tooltip: 'Добавить запись', onPressed: () => _openJournalEditor(),
          icon: const Icon(Icons.add_rounded, color: VirilColors.ice, size: 29)),
        const SizedBox(width: 8),
      ] : null,
    ),
    body: SafeArea(
      child: _section == _DiarySection.thoughts
          ? AnimatedBuilder(
              animation: VirilStore.instance,
              builder: (context, _) {
                final hasEntries = VirilStore.instance.journalEntries.isNotEmpty || _audioEntries.isNotEmpty;
                if (!hasEntries) return const SizedBox.expand();
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: _journalContent(),
                );
              },
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: GlassCard(
                radius: 20,
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (_section == _DiarySection.words) _newWordContent() else _textContent(),
                ]),
              ),
            ),
    ),
  );

  Widget _textContent() {
    final entries = _visibleTextEntries;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: _textController, minLines: 3, maxLines: 7, maxLength: 1200,
        decoration: InputDecoration(
          hintText: 'За что ты благодарен сегодня? Запиши даже маленькую вещь…',
          counterText: '', filled: true,
          fillColor: VirilColors.stoneLight.withValues(alpha: .35),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.all(14)),
        style: const TextStyle(fontSize: 16, height: 1.6)),
      const SizedBox(height: 9),
      Align(alignment: Alignment.centerRight, child: FilledButton.icon(
        onPressed: _saveText, icon: const Icon(Icons.favorite_rounded, size: 15),
        label: const Text('Сохранить благодарность'))),
      _historyHeader(entries.length),
      if (entries.isEmpty)
        const Text('За этот день записей пока нет.', style: TextStyle(color: VirilColors.muted, fontSize: 11))
      else ...entries.map(_entryTile),
    ]);
  }

  List<Map<String, String>> get _visibleJournalEntries {
    final query = _journalSearchController.text.trim().toLowerCase();
    return VirilStore.instance.journalEntries.where((entry) {
      final date = DateTime.tryParse(entry['createdAt'] ?? '');
      final sameDay = date != null && _dateKey(date) == _dateKey(_selectedDate);
      final favorite = !_favoritesOnly || entry['favorite'] == 'true';
      final content = '${entry['title'] ?? ''} ${entry['text'] ?? ''}'.toLowerCase();
      return sameDay && favorite && (query.isEmpty || content.contains(query));
    }).toList();
  }

  Future<void> _openJournalEditor({Map<String, String>? entry}) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _JournalEditorPage(
        entry: entry,
        onSave: (title, text, mood, favorite, voiceBytes) async {
          if (text.trim().isNotEmpty) {
            if (entry == null) {
              await VirilStore.instance.saveJournalEntry(text, title: title, mood: mood, favorite: favorite);
            } else {
              await VirilStore.instance.updateJournalEntry({
                ...entry, 'title': title, 'text': text, 'mood': mood,
                'favorite': favorite ? 'true' : 'false',
              });
            }
          }
          if (voiceBytes != null && voiceBytes.length > 44) {
            final voiceEntry = <String, String>{
              'id': DateTime.now().microsecondsSinceEpoch.toString(),
              'data': base64Encode(voiceBytes),
              'createdAt': DateTime.now().toIso8601String(),
            };
            _audioEntries.insert(0, voiceEntry);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_audioKey, jsonEncode(_audioEntries));
          }
        },
      ),
    ));
    if (mounted) setState(() {});
  }

  Future<void> _toggleJournalFavorite(Map<String, String> entry) async {
    await VirilStore.instance.updateJournalEntry({
      ...entry, 'favorite': entry['favorite'] == 'true' ? 'false' : 'true',
    });
  }

  Future<void> _deleteJournalEntry(Map<String, String> entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VirilColors.stone,
        title: const Text('Удалить запись?'),
        content: const Text('Эту запись нельзя будет восстановить.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: VirilColors.lava),
            onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить')),
        ],
      ),
    );
    if (confirmed == true) await VirilStore.instance.deleteJournalEntry(entry['id'] ?? '');
  }

  Widget _journalContent() {
    final textEntries = VirilStore.instance.journalEntries.toList()
      ..sort((a, b) => (b['createdAt'] ?? '').compareTo(a['createdAt'] ?? ''));
    final audioEntries = _audioEntries.toList()
      ..sort((a, b) => (b['createdAt'] ?? '').compareTo(a['createdAt'] ?? ''));
    if (textEntries.isEmpty && audioEntries.isEmpty) return const SizedBox.shrink();

    final dateKeys = <String>{
      ...textEntries.map((entry) {
        final date = DateTime.tryParse(entry['createdAt'] ?? '') ?? DateTime.now();
        return _dateKey(date);
      }),
      ...audioEntries.map((entry) {
        final date = DateTime.tryParse(entry['createdAt'] ?? '') ?? DateTime.now();
        return _dateKey(date);
      }),
    }.toList()..sort((a, b) => b.compareTo(a));

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final key in dateKeys) ...[
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Row(children: [
            const Icon(Icons.calendar_today_rounded, size: 13, color: VirilColors.gold),
            const SizedBox(width: 7),
            Text(
              key.split('-').reversed.join('.'),
              style: const TextStyle(color: VirilColors.gold, fontSize: 11, fontWeight: FontWeight.w900),
            ),
          ]),
        ),
        for (final entry in textEntries.where((item) {
          final date = DateTime.tryParse(item['createdAt'] ?? '');
          return date != null && _dateKey(date) == key;
        })) _journalEntryCard(entry),
        for (final entry in audioEntries.where((item) {
          final date = DateTime.tryParse(item['createdAt'] ?? '');
          return date != null && _dateKey(date) == key;
        })) _audioJournalEntry(entry),
      ],
    ]);
  }

  Widget _audioJournalEntry(Map<String, String> entry) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: GlassCard(
      radius: 15,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(children: [
        const Icon(Icons.graphic_eq_rounded, color: VirilColors.violet, size: 21),
        const SizedBox(width: 10),
        Expanded(child: Text(
          'Голосовая запись · ${_formatTime(entry['createdAt'])}',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        )),
        IconButton(
          tooltip: 'Воспроизвести',
          onPressed: () => _playAudio(entry),
          icon: Icon(
            _playing && _playingEntryId == entry['id']
              ? Icons.stop_circle_outlined : Icons.play_circle_fill_rounded,
            color: VirilColors.ice,
          ),
        ),
        IconButton(
          tooltip: 'Удалить',
          onPressed: () => _deleteAudioEntry(entry),
          icon: const Icon(Icons.delete_outline_rounded, color: VirilColors.muted, size: 19),
        ),
      ]),
    ),
  );

  Widget _journalEntryCard(Map<String, String> entry) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: GlassCard(radius: 15, padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text((entry['title'] ?? '').isEmpty ? 'Без названия' : entry['title']!,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900))),
          IconButton(visualDensity: VisualDensity.compact,
            onPressed: () => _toggleJournalFavorite(entry),
            icon: Icon(entry['favorite'] == 'true' ? Icons.star_rounded : Icons.star_border_rounded,
              color: VirilColors.gold, size: 19)),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') _openJournalEditor(entry: entry);
              if (value == 'delete') _deleteJournalEntry(entry);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Редактировать')),
              PopupMenuItem(value: 'delete', child: Text('Удалить')),
            ]),
        ]),
        if ((entry['mood'] ?? '').isNotEmpty)
          Text('Настроение: ${entry['mood']}', style: const TextStyle(color: VirilColors.gold, fontSize: 9)),
        const SizedBox(height: 6),
        _JournalMarkupView(text: entry['text'] ?? '', maxLines: 5),
        const SizedBox(height: 7),
        Row(children: [
          const Icon(Icons.schedule_rounded, color: VirilColors.muted, size: 12),
          const SizedBox(width: 4),
          Text(_formatTime(entry['createdAt']), style: const TextStyle(color: VirilColors.muted, fontSize: 9)),
          const Spacer(),
          TextButton(onPressed: () => _openJournalEditor(entry: entry),
            child: const Text('Открыть запись', style: TextStyle(fontSize: 10))),
        ]),
      ])),
  );

  Future<void> _saveNewWord() async {
    final word = _wordController.text.trim();
    final meaning = _meaningController.text.trim();
    if (word.isEmpty || meaning.isEmpty) {
      _showMessage('Добавь слово и его значение.');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> words = [];
    try {
      final raw = prefs.getString(_dictionaryKey);
      if (raw != null) words = (jsonDecode(raw) as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) { words = []; }
    final now = DateTime.now();
    words.insert(0, {
      'id': now.microsecondsSinceEpoch.toString(),
      'word': word,
      'meaning': meaning,
      'example': '',
      'notes': 'Добавлено через раздел «Новые слова»',
      'category': 'Из дневника',
      'kind': _wordKind,
      'language': _wordKind == 'foreign' ? _wordLanguage : '',
      'createdAt': now.toIso8601String(),
      'reviewCount': 0,
      'nextReviewAt': now.toIso8601String(),
    });
    await prefs.setString(_dictionaryKey, jsonEncode(words));
    _savedWords = words;
    _wordController.clear();
    _meaningController.clear();
    if (mounted) {
      setState(() {});
      _showMessage('Слово добавлено в «Мой словарь»');
    }
  }

  static const _studyLanguages = ['Английский', 'Русский', 'Китайский', 'Французский', 'Немецкий', 'Испанский', 'Итальянский', 'Турецкий', 'Фарси', 'Корейский', 'Японский'];

  Widget _newWordContent() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const Text('КАКОЕ СЛОВО ТЫ ХОЧЕШЬ СОХРАНИТЬ?',
      style: TextStyle(color: VirilColors.gold, fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w900)),
    const SizedBox(height: 10),
    Wrap(spacing: 8, runSpacing: 8, children: [
      ChoiceChip(label: const Text('Для изучения языка'), selected: _wordKind == 'foreign',
        onSelected: (_) => setState(() => _wordKind = 'foreign')),
      ChoiceChip(label: const Text('В словарный запас'), selected: _wordKind == 'native',
        onSelected: (_) => setState(() => _wordKind = 'native')),
    ]),
    if (_wordKind == 'foreign') ...[
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        value: _wordLanguage,
        decoration: const InputDecoration(labelText: 'Иностранный язык'),
        items: _studyLanguages.map((language) => DropdownMenuItem(value: language, child: Text(language))).toList(),
        onChanged: (value) => setState(() => _wordLanguage = value ?? 'Английский'),
      ),
    ],
    const SizedBox(height: 10),
    TextField(controller: _wordController, textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: _wordKind == 'foreign' ? 'Слово на выбранном языке' : 'Новое слово или термин',
        filled: true, fillColor: VirilColors.stoneLight.withValues(alpha: .35),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
    const SizedBox(height: 8),
    TextField(controller: _meaningController, minLines: 2, maxLines: 4,
      decoration: InputDecoration(labelText: _wordKind == 'foreign' ? 'Перевод' : 'Значение слова',
        filled: true, fillColor: VirilColors.stoneLight.withValues(alpha: .35),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
    const SizedBox(height: 8),
    Align(alignment: Alignment.centerRight, child: FilledButton.icon(onPressed: _saveNewWord,
      icon: const Icon(Icons.bookmark_add_rounded, size: 15), label: const Text('Сохранить слово'))),
    const SizedBox(height: 8),
    const Text('Слова сохраняются в «Мой словарь». Значение можно посмотреть, нажав на название.',
      style: TextStyle(color: VirilColors.muted, fontSize: 10, height: 1.45)),
    if (_savedWords.isNotEmpty) ...[
      const SizedBox(height: 16),
      const Text('СОХРАНЁННЫЕ СЛОВА', style: TextStyle(color: VirilColors.gold, fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
      const SizedBox(height: 7),
      for (final item in _savedWords.where((item) => item['notes'] == 'Добавлено через раздел «Новые слова»'))
        Container(
          margin: const EdgeInsets.only(bottom: 7),
          decoration: BoxDecoration(color: VirilColors.stoneLight.withValues(alpha: .22), borderRadius: BorderRadius.circular(12), border: Border.all(color: VirilColors.line)),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 12),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            title: Text(item['word']?.toString() ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            subtitle: Text(_formatDateLabel(item['createdAt']?.toString()), style: const TextStyle(color: VirilColors.muted, fontSize: 9)),
            iconColor: VirilColors.gold,
            collapsedIconColor: VirilColors.muted,
            children: [Align(alignment: Alignment.centerLeft, child: Text(item['meaning']?.toString() ?? '', style: const TextStyle(fontSize: 12, height: 1.5)))],
          ),
        ),
    ],
  ]);

  Widget _audioContent() {
    final entries = _visibleAudioEntries;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(
          _recording ? 'Идёт запись…' : 'Голосовая заметка',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        )),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: _recording ? VirilColors.lava : VirilColors.violet),
          onPressed: _toggleRecording,
          icon: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded, size: 16),
          label: Text(_recording ? 'Завершить' : 'Записать', style: const TextStyle(fontSize: 10)),
        ),
      ]),
      const SizedBox(height: 5),
      const Text('Аудиозаметки хранятся на этом устройстве. Для записи потребуется разрешение на микрофон.',
        style: TextStyle(color: VirilColors.muted, fontSize: 9)),
      _historyHeader(entries.length),
      if (entries.isEmpty)
        const Text('За этот день аудиозаписей пока нет.', style: TextStyle(color: VirilColors.muted, fontSize: 9))
      else
        ...entries.map((entry) => ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.graphic_eq_rounded, color: VirilColors.violet, size: 19),
          title: Text('Голосовая заметка · ${_formatTime(entry['createdAt'])}',
            style: const TextStyle(fontSize: 10)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Воспроизвести',
              onPressed: () => _playAudio(entry),
              icon: Icon(_playing && _playingEntryId == entry['id']
                ? Icons.stop_circle_outlined : Icons.play_circle_fill_rounded, color: VirilColors.ice),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Удалить аудиозапись',
              onPressed: () => _deleteAudioEntry(entry),
              icon: const Icon(Icons.delete_outline_rounded, color: VirilColors.muted, size: 18),
            ),
          ]),
        )),
    ]);
  }

  Widget _historyHeader(int count) => Padding(
    padding: const EdgeInsets.only(top: 7, bottom: 3),
    child: Row(children: [
      const Icon(Icons.history_rounded, size: 13, color: VirilColors.gold),
      const SizedBox(width: 4),
      const Text('ИСТОРИЯ ЗА ДЕНЬ', style: TextStyle(color: VirilColors.gold, fontSize: 8, letterSpacing: .8, fontWeight: FontWeight.w900)),
      const Spacer(),
      Text('$count', style: const TextStyle(color: VirilColors.muted, fontSize: 9)),
    ]),
  );

  Widget _entryTile(Map<String, String> entry) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Text('• ${_formatTime(entry['createdAt'])}  ${entry['text'] ?? ''}',
      maxLines: 2, overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: VirilColors.text, fontSize: 9, height: 1.3)),
  );

  String _formatDateLabel(String? value) {
    final date = DateTime.tryParse(value ?? '');
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  String _formatTime(String? value) {
    final date = DateTime.tryParse(value ?? '');
    if (date == null) return '';
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class _JournalEditorPage extends StatefulWidget {
  const _JournalEditorPage({this.entry, required this.onSave});
  final Map<String, String>? entry;
  final Future<void> Function(String title, String text, String mood, bool favorite, Uint8List? voiceBytes) onSave;

  @override
  State<_JournalEditorPage> createState() => _JournalEditorPageState();
}

class _JournalEditorPageState extends State<_JournalEditorPage> {
  static const _draftKey = 'viril.journal.draft.v1';
  late final _MarkupTextController _body;
  late final TextEditingController _title;
  String _mood = '';
  bool _favorite = false;
  bool _saving = false;
  bool _voiceRecording = false;
  Uint8List? _voiceBytes;
  final AudioRecorder _voiceRecorder = AudioRecorder();
  final List<Uint8List> _voiceChunks = [];
  StreamSubscription<Uint8List>? _voiceSubscription;
  Timer? _draftTimer;

  static const _moods = ['Спокойствие', 'Радость', 'Вдохновение', 'Благодарность', 'Размышления', 'Усталость'];

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _title = TextEditingController(text: entry?['title'] ?? '');
    _body = _MarkupTextController(text: entry?['text'] ?? '');
    _mood = entry?['mood'] ?? '';
    _favorite = entry?['favorite'] == 'true';
    _body.addListener(_scheduleDraftSave);
    _title.addListener(_scheduleDraftSave);
    if (entry == null) _restoreDraft();
  }

  Future<void> _restoreDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_draftKey);
    if (raw == null || !mounted || _body.text.isNotEmpty || _title.text.isNotEmpty) return;
    try {
      final draft = jsonDecode(raw) as Map<String, dynamic>;
      _title.text = draft['title'] as String? ?? '';
      _body.text = draft['text'] as String? ?? '';
      if (mounted && _body.text.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Черновик восстановлен')),
        );
      }
    } catch (_) {}
  }

  void _scheduleDraftSave() {
    if (widget.entry != null) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 650), () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftKey, jsonEncode({
        'title': _title.text,
        'text': _body.text,
      }));
    });
    if (mounted) setState(() {});
  }

  void _formatSelection(String marker) {
    final selection = _body.selection;
    if (!selection.isValid || selection.isCollapsed) {
      final value = _body.value;
      final offset = selection.isValid ? selection.baseOffset : value.text.length;
      final insert = '$marker$marker';
      _body.value = value.copyWith(
        text: value.text.replaceRange(offset, offset, insert),
        selection: TextSelection.collapsed(offset: offset + marker.length),
      );
      return;
    }
    final start = selection.start;
    final end = selection.end;
    final selected = _body.text.substring(start, end);
    final wrapped = '$marker$selected$marker';
    _body.value = _body.value.copyWith(
      text: _body.text.replaceRange(start, end, wrapped),
      selection: TextSelection(baseOffset: start + marker.length, extentOffset: start + marker.length + selected.length),
    );
  }

  Future<void> _toggleVoiceRecording() async {
    if (_voiceRecording) {
      await _voiceSubscription?.cancel();
      _voiceSubscription = null;
      await _voiceRecorder.stop();
      final builder = BytesBuilder(copy: false);
      for (final chunk in _voiceChunks) {
        builder.add(chunk);
      }
      final pcm = builder.takeBytes();
      if (pcm.isNotEmpty) _voiceBytes = _makeWav(pcm);
      _voiceChunks.clear();
      if (mounted) setState(() => _voiceRecording = false);
      return;
    }
    if (!await _voiceRecorder.hasPermission()) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Разреши доступ к микрофону для голосовой записи.')),
      );
      return;
    }
    try {
      _voiceChunks.clear();
      final stream = await _voiceRecorder.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 44100,
        numChannels: 1,
      ));
      _voiceSubscription = stream.listen(_voiceChunks.add);
      if (mounted) setState(() {
        _voiceRecording = true;
        _voiceBytes = null;
      });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось начать запись: $error')),
      );
    }
  }

  Uint8List _makeWav(Uint8List pcm) {
    final bytes = ByteData(44 + pcm.length);
    void writeText(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        bytes.setUint8(offset + i, value.codeUnitAt(i));
      }
    }
    writeText(0, 'RIFF');
    bytes.setUint32(4, 36 + pcm.length, Endian.little);
    writeText(8, 'WAVE');
    writeText(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, 44100, Endian.little);
    bytes.setUint32(28, 88200, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeText(36, 'data');
    bytes.setUint32(40, pcm.length, Endian.little);
    bytes.buffer.asUint8List().setRange(44, 44 + pcm.length, pcm);
    return bytes.buffer.asUint8List();
  }

  void _formatSelectionPair(String opening, String closing) {
    final selection = _body.selection;
    if (!selection.isValid || selection.isCollapsed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала выдели фрагмент текста.')),
      );
      return;
    }
    final start = selection.start;
    final end = selection.end;
    final selected = _body.text.substring(start, end);
    final wrapped = '$opening$selected$closing';
    _body.value = _body.value.copyWith(
      text: _body.text.replaceRange(start, end, wrapped),
      selection: TextSelection(
        baseOffset: start + opening.length,
        extentOffset: start + opening.length + selected.length,
      ),
    );
  }

  void _insertBullet() {
    final selection = _body.selection;
    final offset = selection.isValid ? selection.start : _body.text.length;
    final prefix = offset == 0 || _body.text[offset - 1] == '\n' ? '• ' : '\n• ';
    _body.value = _body.value.copyWith(
      text: _body.text.replaceRange(offset, offset, prefix),
      selection: TextSelection.collapsed(offset: offset + prefix.length),
    );
  }

  Future<void> _save() async {
    if (_voiceRecording) await _toggleVoiceRecording();
    final text = _body.text.trim();
    if (text.isEmpty && (_voiceBytes == null || _voiceBytes!.length <= 44)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Добавь текст или запиши голосовую заметку.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(_title.text.trim(), text, _mood, _favorite, _voiceBytes);
      if (widget.entry == null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_draftKey);
      }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить запись: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _voiceSubscription?.cancel();
    _voiceRecorder.dispose();
    _body.removeListener(_scheduleDraftSave);
    _title.removeListener(_scheduleDraftSave);
    _body.dispose();
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.entry == null ? 'Новая запись' : 'Редактирование'),
      backgroundColor: Colors.transparent,
      actions: [
        IconButton(
          tooltip: _favorite ? 'Убрать из избранного' : 'В избранное',
          onPressed: () => setState(() => _favorite = !_favorite),
          icon: Icon(_favorite ? Icons.star_rounded : Icons.star_border_rounded, color: VirilColors.gold),
        ),
        const SizedBox(width: 6),
      ],
    ),
    body: SafeArea(
      child: Column(children: [
        Expanded(child: ListView(
          padding: const EdgeInsets.fromLTRB(17, 8, 17, 16),
          children: [
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              decoration: const InputDecoration(
                hintText: 'Название записи',
                border: InputBorder.none,
                hintStyle: TextStyle(color: VirilColors.muted, fontWeight: FontWeight.w700),
              ),
            ),
            const Divider(color: VirilColors.line, height: 12),
            Row(children: [
              const Icon(Icons.mood_rounded, color: VirilColors.gold, size: 17),
              const SizedBox(width: 8),
              Expanded(child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _mood.isEmpty ? null : _mood,
                  isExpanded: true,
                  hint: const Text('Какое у тебя настроение?', style: TextStyle(fontSize: 12)),
                  items: _moods.map((mood) => DropdownMenuItem(value: mood, child: Text(mood))).toList(),
                  onChanged: (value) => setState(() => _mood = value ?? ''),
                ),
              )),
            ]),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(
                color: VirilColors.stoneLight.withValues(alpha: .28),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: VirilColors.line),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  _FormatButton(icon: Icons.format_bold_rounded, label: 'Жирный', onTap: () => _formatSelection('**')),
                  _FormatButton(icon: Icons.format_italic_rounded, label: 'Курсив', onTap: () => _formatSelection('~~')),
                  _FormatButton(icon: Icons.format_underlined_rounded, label: 'Подчеркнуть', onTap: () => _formatSelection('__')),
                  _FormatButton(icon: Icons.highlight_rounded, label: 'Жёлтое выделение', onTap: () => _formatSelection('==')),
                  PopupMenuButton<String>(
                    tooltip: 'Цвет текста',
                    icon: const Icon(Icons.palette_outlined, color: VirilColors.ice, size: 19),
                    onSelected: (color) => _formatSelectionPair('{$color}', '{/$color}'),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'red', child: Text('Красный текст')),
                      PopupMenuItem(value: 'blue', child: Text('Синий текст')),
                      PopupMenuItem(value: 'green', child: Text('Зелёный текст')),
                      PopupMenuItem(value: 'purple', child: Text('Фиолетовый текст')),
                      PopupMenuItem(value: 'orange', child: Text('Оранжевый текст')),
                    ],
                  ),
                  _FormatButton(icon: Icons.format_list_bulleted_rounded, label: 'Список', onTap: _insertBullet),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              constraints: const BoxConstraints(minHeight: 310),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: VirilColors.stoneLight.withValues(alpha: .22),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: VirilColors.line),
              ),
              child: TextField(
                controller: _body,
                minLines: 14,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 15, height: 1.65, color: VirilColors.text),
                decoration: const InputDecoration(
                  hintText: 'Начни писать…\n\nЭто пространство только для твоих мыслей.',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: VirilColors.muted, height: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              FilledButton.tonalIcon(
                onPressed: _toggleVoiceRecording,
                icon: Icon(_voiceRecording ? Icons.stop_rounded : Icons.mic_rounded,
                  color: _voiceRecording ? VirilColors.lava : VirilColors.ice),
                label: Text(_voiceRecording ? 'Остановить запись' : 'Записать голос'),
              ),
              const SizedBox(width: 9),
              Expanded(child: Text(
                _voiceRecording ? 'Идёт запись голоса…' : _voiceBytes != null ? 'Голосовая запись готова к сохранению' : 'Можно добавить голосовую заметку',
                style: const TextStyle(color: VirilColors.muted, fontSize: 9),
              )),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.cloud_done_outlined, size: 14, color: VirilColors.ice),
              const SizedBox(width: 5),
              Expanded(child: Text(
                widget.entry == null ? 'Черновик автоматически сохраняется на этом устройстве' : 'Изменения вступят в силу после сохранения',
                style: const TextStyle(color: VirilColors.muted, fontSize: 9))),
              Text('${_body.text.length} символов', style: const TextStyle(color: VirilColors.muted, fontSize: 9)),
            ]),
          ],
        )),
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 8, 17, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.bookmark_added_rounded, size: 18),
              label: Text(_saving ? 'Сохраняем…' : 'Сохранить запись'),
            ),
          ),
        ),
      ]),
    ),
  );
}

class _FormatButton extends StatelessWidget {
  const _FormatButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: IconButton(
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
      icon: Icon(icon, size: 19, color: VirilColors.ice),
    ),
  );
}

class _MarkupTextController extends TextEditingController {
  _MarkupTextController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final pattern = RegExp(r'(\*\*[\s\S]*?\*\*|__[\s\S]*?__|==[\s\S]*?==|~~[\s\S]*?~~|\{(?:red|blue|green|purple|orange)\}[\s\S]*?\{/(?:red|blue|green|purple|orange)\})');
    final children = <TextSpan>[];
    var cursor = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > cursor) children.add(TextSpan(text: text.substring(cursor, match.start)));
      final token = match.group(0)!;
      final marker = token.substring(0, 2);
      final isColor = token.startsWith('{');
      final inner = isColor
          ? token.substring(token.indexOf('}') + 1, token.lastIndexOf('{'))
          : token.substring(2, token.length - 2);
      final colorName = isColor ? token.substring(1, token.indexOf('}')) : '';
      final textColor = switch (colorName) {
        'red' => Colors.redAccent,
        'blue' => Colors.lightBlueAccent,
        'green' => Colors.lightGreenAccent,
        'purple' => Colors.purpleAccent,
        'orange' => Colors.orangeAccent,
        _ => null,
      };
      final decoration = marker == '__' ? TextDecoration.underline : TextDecoration.none;
      const hiddenMarkerStyle = TextStyle(fontSize: 0, color: Colors.transparent, height: 0);
      if (isColor) {
        children.add(TextSpan(text: token.substring(0, token.indexOf('}') + 1), style: hiddenMarkerStyle));
      } else {
        children.add(TextSpan(text: marker, style: hiddenMarkerStyle));
      }
      children.add(TextSpan(
        text: inner,
        style: TextStyle(
          fontWeight: marker == '**' ? FontWeight.w900 : FontWeight.normal,
          fontStyle: marker == '~~' ? FontStyle.italic : FontStyle.normal,
          decoration: decoration,
          color: marker == '==' ? Colors.black : textColor ?? (marker == '==' ? Colors.black : null),
          backgroundColor: marker == '==' ? const Color(0xFFFFE45C) : null,
        ),
      ));
      if (isColor) {
        children.add(TextSpan(text: token.substring(token.lastIndexOf('{')), style: hiddenMarkerStyle));
      } else {
        children.add(TextSpan(text: marker, style: hiddenMarkerStyle));
      }
      cursor = match.end;
    }
    if (cursor < text.length) children.add(TextSpan(text: text.substring(cursor)));
    return TextSpan(style: style, children: children);
  }
}

class _JournalMarkupView extends StatelessWidget {
  const _JournalMarkupView({required this.text, this.maxLines});
  final String text;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final controller = _MarkupTextController(text: text);
    final span = controller.buildTextSpan(context: context, style: const TextStyle(
      color: VirilColors.text, fontSize: 12, height: 1.5), withComposing: false);
    controller.dispose();
    return RichText(text: span, maxLines: maxLines, overflow: TextOverflow.ellipsis);
  }
}

