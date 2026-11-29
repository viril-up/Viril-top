import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/theme/viril_colors.dart';

class VirilAiScreen extends StatefulWidget {
  const VirilAiScreen({super.key});

  @override
  State<VirilAiScreen> createState() => _VirilAiScreenState();
}

class _VirilAiScreenState extends State<VirilAiScreen> with SingleTickerProviderStateMixin {
  static const _apiBaseUrl = String.fromEnvironment(
    'VIRIL_AI_API_URL',
    defaultValue: 'https://viril-top.userqwertyuiopplus.workers.dev',
  );

  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _textFocusNode = FocusNode();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _speechInitialized = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _voiceTransition = false;
  DateTime _voiceRestartAllowedAt = DateTime.fromMillisecondsSinceEpoch(0);
  String _recognizedWords = '';
  String _voiceStatus = 'Нажми на микрофон, чтобы начать';
  late final AnimationController _voicePulseController;
  final List<Map<String, String>> _messages = [
    {
      'role': 'assistant',
      'content': 'Привет! Я Viril AI. Чем могу помочь?',
    },
  ];

  bool _sending = false;
  bool _textMode = false;

  bool get _isConfigured => _apiBaseUrl.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _voicePulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1250));
    _configureTts();
  }

  Future<void> _configureTts() async {
    await _tts.setLanguage('ru-RU');
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _tts.setStartHandler(() {
      if (mounted) setState(() => _isSpeaking = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setErrorHandler((_) {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  Future<void> _toggleVoiceInput() async {
    // Web SpeechRecognition may still be shutting down after its "done"
    // callback. Serialize start/stop and leave a short restart window.
    if (_voiceTransition) return;

    if (_isListening || _speech.isListening) {
      _voiceTransition = true;
      if (mounted) setState(() => _voiceStatus = 'Останавливаю микрофон…');
      try {
        await _speech.stop();
      } catch (_) {
        // The recognizer may already have stopped; continue cleanup.
      } finally {
        _voicePulseController.stop();
        _voicePulseController.reset();
        _voiceRestartAllowedAt = DateTime.now().add(const Duration(milliseconds: 650));
        if (mounted) {
          setState(() {
            _isListening = false;
            _voiceStatus = 'Прослушивание остановлено';
          });
        }
        await Future<void>.delayed(const Duration(milliseconds: 650));
        _voiceTransition = false;
      }
      return;
    }

    _voiceTransition = true;
    final wait = _voiceRestartAllowedAt.difference(DateTime.now());
    if (wait > Duration.zero) {
      if (mounted) setState(() => _voiceStatus = 'Микрофон завершает предыдущий сеанс…');
      await Future<void>.delayed(wait);
    }

    if (mounted) setState(() => _voiceStatus = 'Подключаю микрофон…');
    try {
      if (!_speechInitialized) {
        _speechInitialized = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            if (status == 'notListening' || status == 'done') {
              _voicePulseController.stop();
              _voicePulseController.reset();
              _voiceRestartAllowedAt = DateTime.now().add(const Duration(milliseconds: 650));
              setState(() {
                _isListening = false;
                if (_voiceStatus == 'Слушаю вас…' || _voiceStatus == 'Подключаю микрофон…') {
                  _voiceStatus = 'Готов к следующему вопросу';
                }
              });
            } else if (status == 'listening') {
              _voicePulseController.repeat();
              setState(() {
                _isListening = true;
                _voiceStatus = 'Слушаю вас…';
              });
            }
          },
          onError: (error) {
            if (!mounted) return;
            _voicePulseController.stop();
            _voicePulseController.reset();
            _voiceRestartAllowedAt = DateTime.now().add(const Duration(milliseconds: 650));
            setState(() {
              _isListening = false;
              _voiceStatus = _friendlySpeechError(error.errorMsg);
            });
          },
        );
      }
      if (!_speechInitialized) {
        if (mounted) {
          setState(() => _voiceStatus =
              'Распознавание речи недоступно. Разреши микрофон и попробуй Chrome.');
        }
        return;
      }

      await _tts.stop();
      _recognizedWords = '';
      if (mounted) {
        setState(() {
          _isListening = true;
          _voiceStatus = 'Слушаю вас…';
        });
      }
      _voicePulseController.repeat();

      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          setState(() => _recognizedWords = result.recognizedWords);
          _scrollToBottom();
          if (result.recognizedWords.trim().isNotEmpty) {
            setState(() => _voiceStatus = 'Распознано: ${result.recognizedWords}');
          }
          if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
            _finishVoiceInput(result.recognizedWords.trim());
          }
        },
        localeId: 'ru_RU',
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        cancelOnError: true,
      );
    } catch (error) {
      _voiceRestartAllowedAt = DateTime.now().add(const Duration(milliseconds: 650));
      if (mounted) {
        _voicePulseController.stop();
        _voicePulseController.reset();
        setState(() {
          _isListening = false;
          _voiceStatus = _friendlySpeechError(error.toString());
        });
      }
    } finally {
      _voiceTransition = false;
    }
  }

  Future<void> _finishVoiceInput(String recognizedText) async {
    if (_voiceTransition) return;
    _voiceTransition = true;
    try {
      await _speech.stop();
    } catch (_) {
      // Recognition can end itself after delivering a final result.
    }
    _voicePulseController.stop();
    _voicePulseController.reset();
    _voiceRestartAllowedAt = DateTime.now().add(const Duration(milliseconds: 650));
    if (mounted) {
      setState(() {
        _isListening = false;
        _voiceStatus = 'Обрабатываю ваш вопрос…';
      });
    }
    _inputController.text = recognizedText;
    _voiceTransition = false;
    await _sendMessage(speakResponse: true);
  }

  String _friendlySpeechError(String error) {
    final normalized = error.toLowerCase();
    if (normalized.contains('invalidstateerror') ||
        normalized.contains('already started')) {
      return 'Микрофон ещё завершает предыдущий сеанс. Нажми ещё раз через секунду.';
    }
    if (normalized.contains('not-allowed') ||
        normalized.contains('permission') ||
        normalized.contains('denied')) {
      return 'Нет доступа к микрофону. Разреши его для этого сайта в настройках браузера.';
    }
    if (normalized.contains('no-speech')) {
      return 'Речь не обнаружена. Попробуй говорить сразу после нажатия.';
    }
    if (normalized.contains('network')) {
      return 'Сервис распознавания речи недоступен. Проверь интернет.';
    }
    return 'Не удалось запустить распознавание речи. Проверь доступ к микрофону и попробуй снова.';
  }

  Future<void> _speakAnswer(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      if (mounted) setState(() => _isSpeaking = false);
    }
  }

  Future<void> _sendMessage({bool speakResponse = false}) async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _sending) return;

    _inputController.clear();
    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _sending = true;
    });
    _scrollToBottom();

    if (!_isConfigured) {
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': 'Сервер Viril AI ещё не настроен.',
        });
        _sending = false;
      });
      _scrollToBottom();
      return;
    }

    try {
      final uri = Uri.parse('${_apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/api/chat');
      final response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'text/plain;charset=UTF-8'},
            body: jsonEncode({
              'messages': _messages
                  .where((message) =>
                      message['role'] == 'user' || message['role'] == 'assistant')
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 60));

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map ? decoded['error']?.toString() : null;
        throw Exception(message ?? 'Ошибка сервера (${response.statusCode})');
      }
      final answer = decoded is Map
          ? (decoded['response'] ?? decoded['text'] ?? decoded['output_text'])
              ?.toString()
          : null;
      if (answer == null || answer.trim().isEmpty) {
        throw Exception('Сервер вернул пустой ответ');
      }
      if (!mounted) return;
      setState(() => _messages.add({'role': 'assistant', 'content': answer.trim()}));
      if (speakResponse) { if (mounted) setState(() => _voiceStatus = 'Viril AI отвечает голосом…'); await _speakAnswer(answer.trim()); }
    } catch (error) {
      if (!mounted) return;
      setState(() => _messages.add({
            'role': 'assistant',
            'content':
                'Не удалось получить ответ. Проверь интернет и настройки AI-сервера. Детали: $error',
          }));
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _showOfflineInfo() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VirilColors.stone,
        title: const Text('Viril AI · оффлайн-помощник'),
        content: const Text(
          'Эта кнопка пока показывает подготовительный экран. Для настоящего оффлайн-режима нужно выбрать совместимую модель Gemma, скачать её на устройство и подключить локальный движок запуска. После реализации модель будет храниться в памяти телефона, а не в облаке Viril.',
          style: TextStyle(color: VirilColors.muted, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Понятно'),
          ),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _textFocusNode.dispose();
    _speech.cancel();
    _tts.stop();
    _voicePulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      VirilColors.voidBlack,
                      VirilColors.black,
                      VirilColors.midnight,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(17, 8, 12, 0),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: VirilColors.chartBlue.withValues(alpha: .16),
                          border: Border.all(
                            color: VirilColors.chartBlue.withValues(alpha: .62),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: VirilColors.chartBlue.withValues(alpha: .20),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.psychology_alt_rounded,
                            color: VirilColors.chartBlueLight, size: 22),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Viril AI',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w900)),
                            Text('AI-ПОМОЩНИК БЫСТРОГО РЕАГИРОВАНИЯ',
                                style: TextStyle(
                                    color: VirilColors.chartBlueLight,
                                    fontSize: 8,
                                    letterSpacing: 1.0,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Закрыть',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close_rounded,
                            color: VirilColors.text),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  reverseDuration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      axisAlignment: 1,
                      child: child,
                    ),
                  ),
                  child: Container(
                          key: const ValueKey('chat-panel'),
                          constraints: BoxConstraints(
                            maxHeight:
                                MediaQuery.of(context).size.height * .50,
                          ),
                          margin: const EdgeInsets.fromLTRB(15, 0, 15, 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: VirilColors.navy.withValues(alpha: .58),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color:
                                  VirilColors.chartBlue.withValues(alpha: .35),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: VirilColors.chartBlue
                                    .withValues(alpha: .10),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.edit_rounded,
                                      color: VirilColors.chartBlueLight,
                                      size: 17),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text('Написать Viril AI',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13)),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      _textFocusNode.unfocus();
                                      setState(() => _textMode = false);
                                    },
                                    icon: const Icon(Icons.keyboard_arrow_down,
                                        color: VirilColors.muted),
                                  ),
                                ],
                              ),
                              Expanded(
                                child: ListView.builder(
                                  controller: _scrollController,
                                  itemCount: _messages.length +
                                      (_sending ? 1 : 0) +
                                      (_isListening && _recognizedWords.trim().isNotEmpty ? 1 : 0),
                                  itemBuilder: (context, index) {
                                    final hasVoicePreview = _isListening &&
                                        _recognizedWords.trim().isNotEmpty;
                                    if (hasVoicePreview && index == _messages.length) {
                                      return _ChatBubble(
                                        text: _recognizedWords,
                                        isUser: true,
                                      );
                                    }
                                    if (_sending &&
                                        index == _messages.length + (hasVoicePreview ? 1 : 0)) {
                                      return const _TypingIndicator();
                                    }
                                    final message = _messages[index];
                                    return _ChatBubble(
                                      text: message['content'] ?? '',
                                      isUser: message['role'] == 'user',
                                    );
                                  },
                                ),
                              ),
                              if (_textMode)
                                Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _inputController,
                                      focusNode: _textFocusNode,
                                      minLines: 1,
                                      maxLines: 4,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      onSubmitted: (_) => _sendMessage(),
                                      decoration: InputDecoration(
                                        hintText: 'Напиши сообщение...',
                                        filled: true,
                                        fillColor: Colors.black
                                            .withValues(alpha: .22),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 11),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(19),
                                          borderSide: BorderSide(
                                              color: VirilColors.chartBlue
                                                  .withValues(alpha: .3)),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(19),
                                          borderSide: BorderSide(
                                              color: VirilColors.chartBlue
                                                  .withValues(alpha: .3)),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(19),
                                          borderSide: const BorderSide(
                                              color: VirilColors.chartBlue),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Material(
                                    color: VirilColors.chartBlue
                                        .withValues(alpha: .24),
                                    shape: const CircleBorder(),
                                    child: IconButton(
                                      onPressed:
                                          _sending ? null : _sendMessage,
                                      icon: const Icon(
                                          Icons.arrow_upward_rounded,
                                          color: VirilColors.chartBlueLight),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      16, 0, 16, MediaQuery.of(context).padding.bottom > 0 ? 9 : 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 520),
                        curve: Curves.easeOutBack,
                        builder: (context, value, child) => Opacity(
                          opacity: value.clamp(0, 1),
                          child: Transform.translate(
                            offset: Offset(0, 18 * (1 - value)),
                            child: Transform.scale(scale: .88 + .12 * value, child: child),
                          ),
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          height: 137,
                          child: Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 1,
                                child: Container(
                                  height: 38,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(50),
                                    gradient: RadialGradient(
                                      colors: [
                                        VirilColors.chartBlue.withValues(alpha: .25),
                                        VirilColors.chartBlue.withValues(alpha: .09),
                                        Colors.transparent,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: VirilColors.chartBlue.withValues(alpha: .18),
                                        blurRadius: 34,
                                        spreadRadius: 5,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Align(
                                alignment: Alignment.bottomCenter,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Material(
                                      color: Colors.transparent,
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: _toggleVoiceInput,
                                        child: Container(
                                          width: 88,
                                          height: 88,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                VirilColors.chartBlue.withValues(alpha: .40),
                                                VirilColors.violet.withValues(alpha: .18),
                                              ],
                                            ),
                                            border: Border.all(
                                              color: VirilColors.chartBlueLight.withValues(alpha: .82),
                                              width: 1.5,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: VirilColors.chartBlue.withValues(alpha: _isListening ? .56 : .27),
                                                blurRadius: _isListening ? 39 : 26,
                                                spreadRadius: _isListening ? 7 : 2,
                                              ),
                                            ],
                                          ),
                                          child: Stack(alignment: Alignment.center, children: [
                                            if (_isListening) AnimatedBuilder(animation: _voicePulseController, builder: (context, child) {
                                              final t = _voicePulseController.value;
                                              final size = 94.0 + t * 27.0;
                                              return Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: VirilColors.chartBlueLight.withValues(alpha: (1 - t) * .55), width: 1.5)));
                                            }),
                                            Icon(_isListening ? Icons.graphic_eq_rounded : Icons.mic_rounded, color: VirilColors.chartBlueLight, size: 38),
                                          ]),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Text(_isListening ? (_recognizedWords.isEmpty ? 'СЛУШАЮ ВАС…' : _recognizedWords) : (_isSpeaking ? 'ОТВЕЧАЮ ГОЛОСОМ' : 'ГОЛОСОВАЯ СВЯЗЬ'), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: VirilColors.text, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 3),
                                    SizedBox(width: 230, child: Text(_voiceStatus, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: VirilColors.chartBlueLight, fontSize: 9, height: 1.15))),
                                  ],
                                ),
                              ),
                              Positioned(
                                left: 0,
                                bottom: 29,
                                child: SizedBox(
                                  width: 101,
                                  height: 66,
                                  child: OutlinedButton(
                                    onPressed: _showOfflineInfo,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: VirilColors.chartBlueLight,
                                      side: BorderSide(
                                        color: VirilColors.chartBlue.withValues(alpha: .48),
                                      ),
                                      backgroundColor: VirilColors.navy.withValues(alpha: .48),
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.download_rounded, size: 17),
                                        SizedBox(height: 3),
                                        Text(
                                          'Скачать Viril AI оффлайн помощник',
                                          textAlign: TextAlign.center,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 8,
                                            height: 1.05,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 7,
                                bottom: 37,
                                child: Material(
                                  color: VirilColors.navy.withValues(alpha: .48),
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () {
                                      setState(() => _textMode = !_textMode);
                                      if (_textMode) {
                                        Future<void>.delayed(
                                          const Duration(milliseconds: 220),
                                          () {
                                            if (mounted) _textFocusNode.requestFocus();
                                          },
                                        );
                                      } else {
                                        _textFocusNode.unfocus();
                                      }
                                    },
                                    child: Container(
                                      width: 49,
                                      height: 49,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: VirilColors.chartBlue.withValues(alpha: .55),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: VirilColors.chartBlue.withValues(alpha: .16),
                                            blurRadius: 15,
                                            spreadRadius: 1,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(Icons.keyboard_rounded,
                                          color: VirilColors.chartBlueLight, size: 21),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text('VIRIL · БЫСТРЫЙ ДОСТУП',
                          style: TextStyle(
                              color: VirilColors.muted,
                              fontSize: 8,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.text, required this.isUser});

  final String text;
  final bool isUser;

  @override
  Widget build(BuildContext context) => Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints:
              BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: isUser
                ? VirilColors.navyLight.withValues(alpha: .88)
                : VirilColors.stone.withValues(alpha: .82),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: isUser
                  ? VirilColors.chartBlue.withValues(alpha: .35)
                  : VirilColors.line,
            ),
          ),
          child: Text(text,
              style: const TextStyle(
                  fontSize: 12, height: 1.4, color: VirilColors.text)),
        ),
      );
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) => const Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Text('Viril AI печатает…',
              style: TextStyle(color: VirilColors.muted, fontSize: 10)),
        ),
      );
}
