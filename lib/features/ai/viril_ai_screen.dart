import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/data/viril_store.dart';
import '../../core/theme/viril_colors.dart';

class VirilAiScreen extends StatefulWidget {
  const VirilAiScreen({super.key});
  @override
  State<VirilAiScreen> createState() => _VirilAiScreenState();
}

class _VirilAiScreenState extends State<VirilAiScreen> {
  static const _apiBaseUrl = String.fromEnvironment('VIRIL_AI_API_URL',
    defaultValue: 'https://viril-top.userqwertyuiopplus.workers.dev');
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  final List<Map<String, String>> _messages = [
    {'role':'assistant','content':'Привет! Я Viril AI. Помогу организовать развитие, цели и ежедневные задачи.'}
  ];
  bool _sending = false;
  List<_AiTask>? _pendingPlan;
  String _planTitle = '';
  String _planPeriod = 'day';

  static const _suggestions = <_AiSuggestion>[
    _AiSuggestion('План на день','Создай план на день',Icons.today_rounded),
    _AiSuggestion('План на неделю','Создай план на неделю',Icons.date_range_rounded),
    _AiSuggestion('Мои цели','Помоги расставить приоритеты среди моих целей',Icons.flag_rounded),
    _AiSuggestion('Тренировки','Составь простой план тренировок на неделю',Icons.fitness_center_rounded),
    _AiSuggestion('Развитие','Предложи план интеллектуального и духовного развития',Icons.auto_awesome_rounded),
    _AiSuggestion('Мой прогресс','Проанализируй мой прогресс и предложи 3 улучшения',Icons.insights_rounded),
  ];

  @override
  void dispose() { _input.dispose(); _scroll.dispose(); _focus.dispose(); super.dispose(); }

  String _appContext() {
    final store = VirilStore.instance;
    final today = store.dailyTasksFor(DateTime.now());
    final done = today.where((task) => task.completed).length;
    final pending = today.where((task) => !task.completed).map((task) => task.title).take(12).join('; ');
    return 'Контекст Viril: XP=${store.xp}; уровень=${store.level}; активных дней=${store.activeDaysCount}; '
      'всего задач=${store.tasks.length}; задач сегодня=${today.length}; выполнено сегодня=$done; '
      'невыполненные задачи сегодня: ${pending.isEmpty ? "нет" : pending}. '
      'Разделы: Главная, Развитие, Ресурсы, Прогресс, Профиль. Направления: физическое, ментальное, интеллектуальное, духовное. '
      'Не выдумывай данные, которых нет в контексте.';
  }

  bool _isPlanRequest(String text) {
    final s = text.toLowerCase();
    return s.contains('план на день') || s.contains('план на неделю') ||
      s.contains('создай план') || s.contains('составь план') ||
      s.contains('добавь цели') || s.contains('распиши задачи');
  }

  Future<void> _sendMessage([String? suggestion]) async {
    final text = (suggestion ?? _input.text).trim();
    if (text.isEmpty || _sending) return;
    _input.clear();
    FocusScope.of(context).unfocus();
    setState(() { _pendingPlan = null; _messages.add({'role':'user','content':text}); _sending = true; });
    _scrollToBottom();
    try {
      final wantsPlan = _isPlanRequest(text);
      final needsContext = wantsPlan || _needsAppContext(text);
      final enriched = wantsPlan
        ? '$text\n\n${_appContext()}\nВерни только JSON без Markdown: '
          '{"message":"одно короткое предложение","title":"название","period":"day или week",'
          '"tasks":[{"title":"задача до 8 слов","domain":"Физическое/Ментальное/Интеллектуальное/Духовное/Личная цель","xp":5}]} '
          'Создай 3–4 короткие задачи. Без причин выбора и дополнительных пояснений.'
        : needsContext
          ? '$text\n\n${_appContext()}'
          : text;
      final session = Supabase.instance.client.auth.currentSession;
      final accessToken = session?.accessToken;
      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('Войди в аккаунт Viril, чтобы пользоваться AI.');
      }
      // Ordinary questions are independent: do not feed stale app summaries
      // from earlier replies back into the model. Keep history only for plans
      // and explicit questions about the user's own Viril progress.
      final outbound = (wantsPlan || needsContext)
        ? _messages
            .skip(_messages.length > 6 ? _messages.length - 6 : 0)
            .map((m) => Map<String,String>.from(m))
            .toList()
        : <Map<String,String>>[{'role':'user','content':enriched}];
      outbound[outbound.length - 1] = {'role':'user','content':enriched};
      final uri = Uri.parse('${_apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/api/chat');
      final response = await http.post(uri,
        headers: {
          'Content-Type':'application/json; charset=UTF-8',
          'Authorization':'Bearer $accessToken',
        },
        body: jsonEncode({'messages':outbound})).timeout(const Duration(seconds:60));
      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(decoded is Map ? decoded['error'] ?? 'Ошибка сервера ${response.statusCode}' : 'Ошибка сервера');
      }
      final answer = decoded is Map ? (decoded['response'] ?? decoded['text'] ?? decoded['output_text'])?.toString() : null;
      if (answer == null || answer.trim().isEmpty) throw Exception('Сервер вернул пустой ответ');
      final plan = wantsPlan ? _parsePlan(answer) : null;
      if (!mounted) return;
      setState(() {
        if (plan != null && plan.tasks.isNotEmpty) {
          _messages.add({'role':'assistant','content':plan.message});
          _pendingPlan = plan.tasks; _planTitle = plan.title; _planPeriod = plan.period;
        } else {
          _messages.add({'role':'assistant','content':_cleanDisplayText(answer)});
        }
      });
    } catch (error) {
      if (mounted) setState(() => _messages.add({'role':'assistant','content':'Не удалось получить ответ. Проверь интернет и настройки AI-сервера. ${error}'}));
    } finally {
      if (mounted) { setState(() => _sending = false); _scrollToBottom(); }
    }
  }

  bool _needsAppContext(String text) {
    final s = text.toLowerCase();
    return s.contains('мой прогресс') || s.contains('мои задачи') ||
      s.contains('мои цели') || s.contains('сколько у меня xp') ||
      s.contains('сколько опыта') || s.contains('мой уровень') ||
      s.contains('что я выполнил') || s.contains('что осталось');
  }

    String _cleanDisplayText(String value) {
    var text = value
      .replaceAllMapped(RegExp(r'\*\*(.*?)\*\*', dotAll: true), (m) => m.group(1) ?? '')
      .replaceAllMapped(RegExp(r'__(.*?)__', dotAll: true), (m) => m.group(1) ?? '')
      .replaceAllMapped(RegExp(r'`([^`]+)`'), (m) => m.group(1) ?? '')
      .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*_]{3,}\s*$', multiLine: true), '')
      .replaceAll(RegExp(r'\$1', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*\$\s*$', multiLine: true), '')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
    if (text.length > 700) {
      text = text.substring(0, 690).trimRight() + '…';
    }
    return text;
  }
  _AiPlan? _parsePlan(String raw) {
    try {
      final value = raw.trim();
      // Locate the JSON object directly; avoid fragile regex interpolation in Dart strings.
      final a = value.indexOf('{'), b = value.lastIndexOf('}');
      if (a < 0 || b <= a) return null;
      final data = jsonDecode(value.substring(a,b+1));
      if (data is! Map || data['tasks'] is! List) return null;
      final tasks = (data['tasks'] as List).whereType<Map>().map((item) {
        final title = item['title']?.toString().trim() ?? '';
        if (title.isEmpty) return null;
        final xp = item['xp'] is num ? (item['xp'] as num).toInt() : 5;
        return _AiTask(title, item['domain']?.toString() ?? 'Личная цель', xp == 10 ? 10 : 5);
      }).whereType<_AiTask>().take(8).toList();
      if (tasks.isEmpty) return null;
      return _AiPlan(data['message']?.toString() ?? 'Подготовил план. Проверь задачи и добавь их в Viril.',
        data['title']?.toString() ?? 'План от Viril AI',
        data['period']?.toString() == 'week' ? 'week' : 'day', tasks);
    } catch (_) { return null; }
  }

  Future<void> _addPlan() async {
    final plan = _pendingPlan;
    if (plan == null) return;
    for (final task in plan) {
      await VirilStore.instance.addTask(task.title, task.domain, period:_planPeriod, xpReward:task.xp);
    }
    if (!mounted) return;
    setState(() {
      _messages.add({'role':'assistant','content':'Готово! Добавил ${plan.length} задач в цели Viril.'});
      _pendingPlan = null;
    });
    _scrollToBottom();
  }

  void _offlineInfo() {
    showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      backgroundColor:VirilColors.stone,
      title:const Text('Viril AI · офлайн-версия'),
      content:const Text('Кнопка офлайн-версии предусмотрена. Сама загрузка модели пока не активирована: для неё нужно подключить локальный движок Gemma и совместимую модель для устройства. Онлайн-помощник продолжит работать через сервер Viril.',
        style:TextStyle(color:VirilColors.muted,height:1.45)),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Понятно'))],
    ));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent,
        duration:const Duration(milliseconds:260),curve:Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor:VirilColors.voidBlack, resizeToAvoidBottomInset:true,
    body:DecoratedBox(
      decoration:const BoxDecoration(gradient:LinearGradient(
        begin:Alignment.topCenter,end:Alignment.bottomCenter,
        colors:[VirilColors.voidBlack,VirilColors.black,VirilColors.midnight])),
      child:SafeArea(child:Column(children:[
        _header(),
        Expanded(child:ListView.builder(
          controller:_scroll,padding:const EdgeInsets.fromLTRB(18,18,18,18),
          itemCount:_messages.length+(_sending?1:0),
          itemBuilder:(context,index) {
            if (_sending && index==_messages.length) return const _Typing();
            final m=_messages[index];
            return _ChatMessage(text:m['content']??'',isUser:m['role']=='user');
          })),
        if (_pendingPlan != null) _planCard(),
        if (_messages.length<=1) _suggestionList(),
        _composer(),
      ]))),
  );

  Widget _header() => Padding(
    padding:const EdgeInsets.fromLTRB(18,10,14,12),
    child:Row(children:[
      Container(width:42,height:42,decoration:BoxDecoration(
        shape:BoxShape.circle,color:VirilColors.chartBlue.withValues(alpha:.14),
        border:Border.all(color:VirilColors.chartBlue.withValues(alpha:.48))),
        child:const Icon(Icons.psychology_alt_rounded,color:VirilColors.chartBlueLight,size:24)),
      const SizedBox(width:12),
      const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Viril AI',style:TextStyle(fontSize:19,fontWeight:FontWeight.w900)),
        SizedBox(height:2),
        Text('ТВОЙ ПОМОЩНИК В РАЗВИТИИ',style:TextStyle(
          color:VirilColors.chartBlueLight,fontSize:9,letterSpacing:1.1,fontWeight:FontWeight.w800)),
      ])),
      OutlinedButton.icon(onPressed:_offlineInfo,
        style:OutlinedButton.styleFrom(foregroundColor:VirilColors.chartBlueLight,
          side:BorderSide(color:VirilColors.chartBlue.withValues(alpha:.42)),
          padding:const EdgeInsets.symmetric(horizontal:10,vertical:9),
          shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13))),
        icon:const Icon(Icons.download_rounded,size:17),
        label:const Text('Офлайн',style:TextStyle(fontSize:11,fontWeight:FontWeight.w800))),
      const SizedBox(width:5),
      IconButton(tooltip:'Закрыть',onPressed:()=>Navigator.of(context).maybePop(),
        icon:const Icon(Icons.close_rounded,color:VirilColors.text)),
    ]));

  Widget _suggestionList() => Padding(
    padding:const EdgeInsets.fromLTRB(18,5,18,12),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('БЫСТРЫЕ ПОДСКАЗКИ',style:TextStyle(
        color:VirilColors.muted,fontSize:9,letterSpacing:1.2,fontWeight:FontWeight.w800)),
      const SizedBox(height:9),
      Wrap(spacing:8,runSpacing:8,children:_suggestions.map((item)=>Material(
        color:VirilColors.navy.withValues(alpha:.38),borderRadius:BorderRadius.circular(18),
        child:InkWell(borderRadius:BorderRadius.circular(18),onTap:_sending?null:()=>_sendMessage(item.prompt),
          child:Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:9),
            decoration:BoxDecoration(borderRadius:BorderRadius.circular(18),
              border:Border.all(color:VirilColors.chartBlue.withValues(alpha:.16))),
            child:Row(mainAxisSize:MainAxisSize.min,children:[
              Icon(item.icon,size:14,color:VirilColors.chartBlueLight),const SizedBox(width:6),
              Text(item.label,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700)),
            ]))))).toList()),
    ]));

  Widget _planCard() {
    final plan = _pendingPlan!;
    return Container(margin:const EdgeInsets.fromLTRB(18,0,18,12),padding:const EdgeInsets.all(14),
      decoration:BoxDecoration(color:VirilColors.navy.withValues(alpha:.58),
        borderRadius:BorderRadius.circular(18),
        border:Border.all(color:VirilColors.chartBlue.withValues(alpha:.30))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[
          const Icon(Icons.auto_awesome_rounded,color:VirilColors.chartBlueLight,size:18),
          const SizedBox(width:8),
          Expanded(child:Text(_planTitle,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:14))),
          Text(_planPeriod=='week'?'НЕДЕЛЯ':'СЕГОДНЯ',style:const TextStyle(
            color:VirilColors.chartBlueLight,fontSize:9,fontWeight:FontWeight.w900,letterSpacing:.8)),
        ]),
        const SizedBox(height:9),
        ...plan.map((task)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),
          child:Row(children:[
            const Icon(Icons.circle,size:6,color:VirilColors.chartBlueLight),const SizedBox(width:9),
            Expanded(child:Text(task.title,style:const TextStyle(fontSize:13,height:1.3))),
            Text('${task.xp} XP',style:const TextStyle(color:VirilColors.muted,fontSize:10)),
          ]))),
        const SizedBox(height:10),
        SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:_addPlan,
          style:FilledButton.styleFrom(backgroundColor:VirilColors.chartBlue.withValues(alpha:.85),
            foregroundColor:Colors.white,padding:const EdgeInsets.symmetric(vertical:12),
            shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),
          icon:const Icon(Icons.add_task_rounded,size:18),
          label:const Text('Добавить задачи в Viril',style:TextStyle(fontWeight:FontWeight.w800)))),
      ]));
  }

  Widget _composer() => Container(
    padding:const EdgeInsets.fromLTRB(15,10,15,14),
    decoration:BoxDecoration(color:VirilColors.voidBlack.withValues(alpha:.94),
      border:Border(top:BorderSide(color:VirilColors.chartBlue.withValues(alpha:.13)))),
    child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
      Expanded(child:Container(constraints:const BoxConstraints(minHeight:50,maxHeight:130),
        decoration:BoxDecoration(color:VirilColors.navy.withValues(alpha:.62),
          borderRadius:BorderRadius.circular(17),
          border:Border.all(color:VirilColors.chartBlue.withValues(alpha:.28))),
        child:TextField(controller:_input,focusNode:_focus,minLines:1,maxLines:4,
          textInputAction:TextInputAction.send,onSubmitted:(_)=>_sendMessage(),
          style:const TextStyle(fontSize:15,height:1.35,color:VirilColors.text),
          decoration:const InputDecoration(hintText:'Написать сообщение…',
            hintStyle:TextStyle(color:VirilColors.muted,fontSize:14),border:InputBorder.none,
            contentPadding:EdgeInsets.symmetric(horizontal:16,vertical:14))))),
      const SizedBox(width:9),
      Container(width:50,height:50,decoration:BoxDecoration(
        gradient:const LinearGradient(colors:[VirilColors.chartBlue,VirilColors.violet]),
        borderRadius:BorderRadius.circular(16),
        boxShadow:[BoxShadow(color:VirilColors.chartBlue.withValues(alpha:.22),blurRadius:16)]),
        child:IconButton(onPressed:_sending?null:()=>_sendMessage(),tooltip:'Отправить',
          icon:_sending?const SizedBox(width:19,height:19,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white))
            :const Icon(Icons.arrow_upward_rounded,color:Colors.white,size:23))),
    ]));

}

class _AiSuggestion { const _AiSuggestion(this.label,this.prompt,this.icon); final String label,prompt; final IconData icon; }
class _AiTask { const _AiTask(this.title,this.domain,this.xp); final String title,domain; final int xp; }
class _AiPlan { const _AiPlan(this.message,this.title,this.period,this.tasks); final String message,title,period; final List<_AiTask> tasks; }

class _ChatMessage extends StatelessWidget {
  const _ChatMessage({required this.text,required this.isUser});
  final String text; final bool isUser;
  @override
  Widget build(BuildContext context)=>Align(
    alignment:isUser?Alignment.centerRight:Alignment.centerLeft,
    child:Container(constraints:BoxConstraints(maxWidth:MediaQuery.of(context).size.width*.90),
      margin:const EdgeInsets.only(bottom:15),padding:const EdgeInsets.symmetric(horizontal:16,vertical:14),
      decoration:BoxDecoration(
        color:isUser?VirilColors.chartBlue.withValues(alpha:.20):VirilColors.navy.withValues(alpha:.52),
        borderRadius:BorderRadius.circular(18),
        border:Border.all(color:isUser?VirilColors.chartBlue.withValues(alpha:.30):VirilColors.line.withValues(alpha:.45))),
      child:SelectableText(text,style:TextStyle(color:VirilColors.text,fontSize:16,height:1.55,
        fontWeight:isUser?FontWeight.w600:FontWeight.w500))));
}
class _Typing extends StatelessWidget {
  const _Typing();
  @override
  Widget build(BuildContext context)=>Align(alignment:Alignment.centerLeft,
    child:Container(margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.symmetric(horizontal:16,vertical:13),
      decoration:BoxDecoration(color:VirilColors.navy.withValues(alpha:.52),borderRadius:BorderRadius.circular(16)),
      child:const Row(mainAxisSize:MainAxisSize.min,children:[
        SizedBox(width:14,height:14,child:CircularProgressIndicator(strokeWidth:2,color:VirilColors.chartBlueLight)),
        SizedBox(width:10),Text('Viril AI думает…',style:TextStyle(color:VirilColors.muted,fontSize:12)),
      ])));
}
, multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*+]\s+', multiLine: true), '• ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
    if (text.length > 1100) {
      text = text.substring(0, 1090).trimRight() + '…';
    }
    return text;
  }
  _AiPlan? _parsePlan(String raw) {
    try {
      final value = raw.trim();
      // Locate the JSON object directly; avoid fragile regex interpolation in Dart strings.
      final a = value.indexOf('{'), b = value.lastIndexOf('}');
      if (a < 0 || b <= a) return null;
      final data = jsonDecode(value.substring(a,b+1));
      if (data is! Map || data['tasks'] is! List) return null;
      final tasks = (data['tasks'] as List).whereType<Map>().map((item) {
        final title = item['title']?.toString().trim() ?? '';
        if (title.isEmpty) return null;
        final xp = item['xp'] is num ? (item['xp'] as num).toInt() : 5;
        return _AiTask(title, item['domain']?.toString() ?? 'Личная цель', xp == 10 ? 10 : 5);
      }).whereType<_AiTask>().take(8).toList();
      if (tasks.isEmpty) return null;
      return _AiPlan(data['message']?.toString() ?? 'Подготовил план. Проверь задачи и добавь их в Viril.',
        data['title']?.toString() ?? 'План от Viril AI',
        data['period']?.toString() == 'week' ? 'week' : 'day', tasks);
    } catch (_) { return null; }
  }

  Future<void> _addPlan() async {
    final plan = _pendingPlan;
    if (plan == null) return;
    for (final task in plan) {
      await VirilStore.instance.addTask(task.title, task.domain, period:_planPeriod, xpReward:task.xp);
    }
    if (!mounted) return;
    setState(() {
      _messages.add({'role':'assistant','content':'Готово! Добавил ${plan.length} задач в цели Viril.'});
      _pendingPlan = null;
    });
    _scrollToBottom();
  }

  void _offlineInfo() {
    showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      backgroundColor:VirilColors.stone,
      title:const Text('Viril AI · офлайн-версия'),
      content:const Text('Кнопка офлайн-версии предусмотрена. Сама загрузка модели пока не активирована: для неё нужно подключить локальный движок Gemma и совместимую модель для устройства. Онлайн-помощник продолжит работать через сервер Viril.',
        style:TextStyle(color:VirilColors.muted,height:1.45)),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Понятно'))],
    ));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent,
        duration:const Duration(milliseconds:260),curve:Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor:VirilColors.voidBlack, resizeToAvoidBottomInset:true,
    body:DecoratedBox(
      decoration:const BoxDecoration(gradient:LinearGradient(
        begin:Alignment.topCenter,end:Alignment.bottomCenter,
        colors:[VirilColors.voidBlack,VirilColors.black,VirilColors.midnight])),
      child:SafeArea(child:Column(children:[
        _header(),
        Expanded(child:ListView.builder(
          controller:_scroll,padding:const EdgeInsets.fromLTRB(18,18,18,18),
          itemCount:_messages.length+(_sending?1:0),
          itemBuilder:(context,index) {
            if (_sending && index==_messages.length) return const _Typing();
            final m=_messages[index];
            return _ChatMessage(text:m['content']??'',isUser:m['role']=='user');
          })),
        if (_pendingPlan != null) _planCard(),
        if (_messages.length<=1) _suggestionList(),
        _composer(),
      ]))),
  );

  Widget _header() => Padding(
    padding:const EdgeInsets.fromLTRB(18,10,14,12),
    child:Row(children:[
      Container(width:42,height:42,decoration:BoxDecoration(
        shape:BoxShape.circle,color:VirilColors.chartBlue.withValues(alpha:.14),
        border:Border.all(color:VirilColors.chartBlue.withValues(alpha:.48))),
        child:const Icon(Icons.psychology_alt_rounded,color:VirilColors.chartBlueLight,size:24)),
      const SizedBox(width:12),
      const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Viril AI',style:TextStyle(fontSize:19,fontWeight:FontWeight.w900)),
        SizedBox(height:2),
        Text('ТВОЙ ПОМОЩНИК В РАЗВИТИИ',style:TextStyle(
          color:VirilColors.chartBlueLight,fontSize:9,letterSpacing:1.1,fontWeight:FontWeight.w800)),
      ])),
      OutlinedButton.icon(onPressed:_offlineInfo,
        style:OutlinedButton.styleFrom(foregroundColor:VirilColors.chartBlueLight,
          side:BorderSide(color:VirilColors.chartBlue.withValues(alpha:.42)),
          padding:const EdgeInsets.symmetric(horizontal:10,vertical:9),
          shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13))),
        icon:const Icon(Icons.download_rounded,size:17),
        label:const Text('Офлайн',style:TextStyle(fontSize:11,fontWeight:FontWeight.w800))),
      const SizedBox(width:5),
      IconButton(tooltip:'Закрыть',onPressed:()=>Navigator.of(context).maybePop(),
        icon:const Icon(Icons.close_rounded,color:VirilColors.text)),
    ]));

  Widget _suggestionList() => Padding(
    padding:const EdgeInsets.fromLTRB(18,5,18,12),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('БЫСТРЫЕ ПОДСКАЗКИ',style:TextStyle(
        color:VirilColors.muted,fontSize:9,letterSpacing:1.2,fontWeight:FontWeight.w800)),
      const SizedBox(height:9),
      Wrap(spacing:8,runSpacing:8,children:_suggestions.map((item)=>Material(
        color:VirilColors.navy.withValues(alpha:.38),borderRadius:BorderRadius.circular(18),
        child:InkWell(borderRadius:BorderRadius.circular(18),onTap:_sending?null:()=>_sendMessage(item.prompt),
          child:Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:9),
            decoration:BoxDecoration(borderRadius:BorderRadius.circular(18),
              border:Border.all(color:VirilColors.chartBlue.withValues(alpha:.16))),
            child:Row(mainAxisSize:MainAxisSize.min,children:[
              Icon(item.icon,size:14,color:VirilColors.chartBlueLight),const SizedBox(width:6),
              Text(item.label,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700)),
            ]))))).toList()),
    ]));

  Widget _planCard() {
    final plan = _pendingPlan!;
    return Container(margin:const EdgeInsets.fromLTRB(18,0,18,12),padding:const EdgeInsets.all(14),
      decoration:BoxDecoration(color:VirilColors.navy.withValues(alpha:.58),
        borderRadius:BorderRadius.circular(18),
        border:Border.all(color:VirilColors.chartBlue.withValues(alpha:.30))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[
          const Icon(Icons.auto_awesome_rounded,color:VirilColors.chartBlueLight,size:18),
          const SizedBox(width:8),
          Expanded(child:Text(_planTitle,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:14))),
          Text(_planPeriod=='week'?'НЕДЕЛЯ':'СЕГОДНЯ',style:const TextStyle(
            color:VirilColors.chartBlueLight,fontSize:9,fontWeight:FontWeight.w900,letterSpacing:.8)),
        ]),
        const SizedBox(height:9),
        ...plan.map((task)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),
          child:Row(children:[
            const Icon(Icons.circle,size:6,color:VirilColors.chartBlueLight),const SizedBox(width:9),
            Expanded(child:Text(task.title,style:const TextStyle(fontSize:13,height:1.3))),
            Text('${task.xp} XP',style:const TextStyle(color:VirilColors.muted,fontSize:10)),
          ]))),
        const SizedBox(height:10),
        SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:_addPlan,
          style:FilledButton.styleFrom(backgroundColor:VirilColors.chartBlue.withValues(alpha:.85),
            foregroundColor:Colors.white,padding:const EdgeInsets.symmetric(vertical:12),
            shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),
          icon:const Icon(Icons.add_task_rounded,size:18),
          label:const Text('Добавить задачи в Viril',style:TextStyle(fontWeight:FontWeight.w800)))),
      ]));
  }

  Widget _composer() => Container(
    padding:const EdgeInsets.fromLTRB(15,10,15,14),
    decoration:BoxDecoration(color:VirilColors.voidBlack.withValues(alpha:.94),
      border:Border(top:BorderSide(color:VirilColors.chartBlue.withValues(alpha:.13)))),
    child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
      Expanded(child:Container(constraints:const BoxConstraints(minHeight:50,maxHeight:130),
        decoration:BoxDecoration(color:VirilColors.navy.withValues(alpha:.62),
          borderRadius:BorderRadius.circular(17),
          border:Border.all(color:VirilColors.chartBlue.withValues(alpha:.28))),
        child:TextField(controller:_input,focusNode:_focus,minLines:1,maxLines:4,
          textInputAction:TextInputAction.send,onSubmitted:(_)=>_sendMessage(),
          style:const TextStyle(fontSize:15,height:1.35,color:VirilColors.text),
          decoration:const InputDecoration(hintText:'Написать сообщение…',
            hintStyle:TextStyle(color:VirilColors.muted,fontSize:14),border:InputBorder.none,
            contentPadding:EdgeInsets.symmetric(horizontal:16,vertical:14))))),
      const SizedBox(width:9),
      Container(width:50,height:50,decoration:BoxDecoration(
        gradient:const LinearGradient(colors:[VirilColors.chartBlue,VirilColors.violet]),
        borderRadius:BorderRadius.circular(16),
        boxShadow:[BoxShadow(color:VirilColors.chartBlue.withValues(alpha:.22),blurRadius:16)]),
        child:IconButton(onPressed:_sending?null:()=>_sendMessage(),tooltip:'Отправить',
          icon:_sending?const SizedBox(width:19,height:19,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white))
            :const Icon(Icons.arrow_upward_rounded,color:Colors.white,size:23))),
    ]));

}

class _AiSuggestion { const _AiSuggestion(this.label,this.prompt,this.icon); final String label,prompt; final IconData icon; }
class _AiTask { const _AiTask(this.title,this.domain,this.xp); final String title,domain; final int xp; }
class _AiPlan { const _AiPlan(this.message,this.title,this.period,this.tasks); final String message,title,period; final List<_AiTask> tasks; }

class _ChatMessage extends StatelessWidget {
  const _ChatMessage({required this.text,required this.isUser});
  final String text; final bool isUser;
  @override
  Widget build(BuildContext context)=>Align(
    alignment:isUser?Alignment.centerRight:Alignment.centerLeft,
    child:Container(constraints:BoxConstraints(maxWidth:MediaQuery.of(context).size.width*.90),
      margin:const EdgeInsets.only(bottom:15),padding:const EdgeInsets.symmetric(horizontal:16,vertical:14),
      decoration:BoxDecoration(
        color:isUser?VirilColors.chartBlue.withValues(alpha:.20):VirilColors.navy.withValues(alpha:.52),
        borderRadius:BorderRadius.circular(18),
        border:Border.all(color:isUser?VirilColors.chartBlue.withValues(alpha:.30):VirilColors.line.withValues(alpha:.45))),
      child:SelectableText(text,style:TextStyle(color:VirilColors.text,fontSize:16,height:1.55,
        fontWeight:isUser?FontWeight.w600:FontWeight.w500))));
}
class _Typing extends StatelessWidget {
  const _Typing();
  @override
  Widget build(BuildContext context)=>Align(alignment:Alignment.centerLeft,
    child:Container(margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.symmetric(horizontal:16,vertical:13),
      decoration:BoxDecoration(color:VirilColors.navy.withValues(alpha:.52),borderRadius:BorderRadius.circular(16)),
      child:const Row(mainAxisSize:MainAxisSize.min,children:[
        SizedBox(width:14,height:14,child:CircularProgressIndicator(strokeWidth:2,color:VirilColors.chartBlueLight)),
        SizedBox(width:10),Text('Viril AI думает…',style:TextStyle(color:VirilColors.muted,fontSize:12)),
      ])));
}
