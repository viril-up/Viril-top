import 'dart:async';
import '../../core/localization/viril_localizations.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/viril_colors.dart';
import '../viril_identity/presentation/public_profile_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final _search = TextEditingController();
  int _tab = 0;
  int _reload = 0;
  bool _searching = false;
  List<Map<String, dynamic>> _results = [];
  SupabaseClient get _db => SupabaseService.client;
  String? get _uid => _db.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 2).toInt();
  }

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  void _refresh() => setState(() => _reload++);

  Future<void> _findUsers(String value) async {
    final query = value.trim().replaceFirst(RegExp(r'^@'), '');
    if (query.isEmpty || _uid == null) {
      setState(() { _results = []; _searching = false; });
      return;
    }
    setState(() => _searching = true);
    try {
      final rows = await _db.rpc('viril_search_users', params: {'p_query': query});
      if (!mounted) return;
      setState(() {
        _results = (rows as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _searching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _searching = false);
      _message('${context.tr('Не удалось выполнить поиск:')} $e');
    }
  }

  Future<List<Map<String, dynamic>>> _friends() async {
    final uid = _uid;
    if (uid == null) return [];
    final rows = await _db.from('friendships').select('user_low,user_high')
      .or('user_low.eq.$uid,user_high.eq.$uid');
    final ids = (rows as List).map((r) =>
      r['user_low'] == uid ? r['user_high'].toString() : r['user_low'].toString()).toList();
    if (ids.isEmpty) return [];
    final profiles = await _db.from('profiles')
      .select('user_id,public_id,nickname,full_name,avatar_url')
      .inFilter('user_id', ids);
    return (profiles as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> _incomingRequests() async {
    final uid = _uid;
    if (uid == null) return [];
    final rows = await _db.from('friend_requests')
      .select('id,requester_id,created_at')
      .eq('recipient_id', uid).eq('status', 'pending')
      .order('created_at', ascending: false);
    final requests = (rows as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    if (requests.isEmpty) return [];
    final ids = requests.map((e) => e['requester_id'].toString()).toList();
    final profiles = await _db.from('profiles')
      .select('user_id,public_id,nickname,full_name,avatar_url').inFilter('user_id', ids);
    final byId = {for (final p in profiles as List) p['user_id'].toString(): Map<String,dynamic>.from(p as Map)};
    return requests.map((r) => {...r, 'profile': byId[r['requester_id'].toString()] ?? {}}).toList();
  }

  Future<List<Map<String, dynamic>>> _conversations() async {
    final uid = _uid;
    if (uid == null) return [];
    final rows = await _db.rpc('viril_list_dm_peers');
    final peers = (rows as List).map((e) => Map<String,dynamic>.from(e as Map)).toList();
    final output = <Map<String, dynamic>>[];
    for (final item in peers) {
      final id = item['conversation_id'].toString();
      final peer = item['peer_user_id'].toString();
      final profileRows = await _db.from('profiles')
        .select('user_id,public_id,nickname,full_name,avatar_url').eq('user_id', peer).limit(1);
      if ((profileRows as List).isEmpty) continue;
      final lastRows = await _db.from('dm_messages')
        .select('body,created_at').eq('conversation_id', id)
        .order('created_at', ascending: false).limit(1);
      final last = (lastRows as List).isEmpty ? null : lastRows.first;
      output.add({
        'conversation_id': id,
        'profile': Map<String,dynamic>.from(profileRows.first as Map),
        'last_message': last == null ? 'Начните общение' : last['body'].toString(),
        'created_at': last == null ? '' : last['created_at'].toString(),
      });
    }
    output.sort((a,b) => b['created_at'].toString().compareTo(a['created_at'].toString()));
    return output;
  }

  Future<void> _sendRequest(Map<String, dynamic> person) async {
    try {
      await _db.rpc('viril_send_friend_request', params: {'p_recipient_id': person['user_id']});
      _message(context.tr('Заявка отправлена. После взаимного подтверждения откроется чат.'));
      await _findUsers(_search.text);
      _refresh();
    } catch (e) { _message(_friendlyError(e)); }
  }

  Future<void> _respond(Map<String, dynamic> request, bool accept) async {
    try {
      await _db.rpc('viril_respond_friend_request', params: {
        'p_request_id': request['id'], 'p_accept': accept,
      });
      _message(accept ? 'Теперь вы друзья. Можно начинать переписку.' : 'Заявка отклонена.');
      _refresh();
    } catch (e) { _message(_friendlyError(e)); }
  }

  Future<void> _openPublicProfile(Map<String, dynamic> person) async {
    final userId = person['user_id']?.toString() ?? '';
    if (userId.isEmpty || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => PublicProfileScreen(person: person),
    ));
  }

  Future<void> _openChat(Map<String, dynamic> person) async {
    try {
      final id = await _db.rpc('viril_create_dm', params: {'p_friend_id': person['user_id']});
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => _DirectChatScreen(conversationId: id.toString(), person: person),
      ));
      _refresh();
    } catch (e) { _message(_friendlyError(e)); }
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('Already friends')) return 'Этот пользователь уже у тебя в друзьях.';
    if (text.contains('already pending')) return 'Заявка уже отправлена или обработана.';
    if (text.contains('Mutual friendship required')) return 'Для переписки сначала нужно стать друзьями.';
    if (text.contains('Authentication required')) return 'Войди в аккаунт Viril, чтобы пользоваться друзьями и сообщениями.';
    return 'Не удалось выполнить действие. Проверь подключение и попробуй ещё раз.';
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    if (_uid == null) {
      return Scaffold(appBar: AppBar(title: Text(context.tr('Личные сообщения'))),
        body: Center(child: Padding(padding: EdgeInsets.all(24),
          child: Text(context.tr('Войди в аккаунт Viril, чтобы добавлять друзей и переписываться.'), textAlign: TextAlign.center))));
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        titleSpacing: 20,
        title: Text(context.tr('Личные сообщения'),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.4)),
        actions: [
          IconButton(tooltip: 'Обновить', onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded, color: VirilColors.ice)),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: VirilColors.black.withValues(alpha: .82),
              borderRadius: BorderRadius.circular(17), border: Border.all(color: VirilColors.line)),
            child: Row(children: [
              _tabButton('Чаты', Icons.chat_bubble_rounded, 0),
              _tabButton('Друзья', Icons.people_alt_rounded, 1),
              _tabButton('Заявки', Icons.person_add_alt_1_rounded, 2),
            ]),
          ),
          const SizedBox(height: 16),
          Expanded(child: IndexedStack(index: _tab, children: [_chats(), _friendsTab(), _requestsTab()])),
        ]),
      )),
    );
  }

  Widget _tabButton(String title, IconData icon, int index) => Expanded(child: InkWell(
    onTap: () => setState(() => _tab = index),
    borderRadius: BorderRadius.circular(12),
    child: AnimatedContainer(duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: _tab == index ? VirilColors.navyLight.withValues(alpha: .72) : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _tab == index ? VirilColors.chartBlue.withValues(alpha: .42) : Colors.transparent)),
      child: Column(children: [
        Icon(icon, size: 19, color: _tab == index ? VirilColors.chartBlueLight : VirilColors.muted),
        const SizedBox(height: 5),
        Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900,
          color: _tab == index ? VirilColors.ice : VirilColors.muted)),
      ]),
    ),
  ));

  Widget _chats() => FutureBuilder<List<Map<String,dynamic>>>(
    key: ValueKey('chats$_reload'), future: _conversations(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return _errorState(snapshot.error);
      final rows = snapshot.data ?? [];
      if (rows.isEmpty) return _empty('Пока нет диалогов', 'Добавь пользователя в друзья — после подтверждения можно будет начать переписку.');
      return ListView.separated(itemCount: rows.length, separatorBuilder: (_,__) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final row = rows[i]; final p = row['profile'] as Map<String,dynamic>;
          return _personTile(p, subtitle: row['last_message'].toString(),
            trailing: const Icon(Icons.chevron_right_rounded, color: VirilColors.gold),
            onTap: () => _openChat(p));
        });
    });

  Widget _friendsTab() => Column(children: [
    TextField(controller: _search, onChanged: _findUsers,
      decoration: InputDecoration(hintText: 'Найти по ID или никнейму',
        prefixIcon: const Icon(Icons.search_rounded, color: VirilColors.gold),
        suffixIcon: _search.text.isEmpty ? null : IconButton(onPressed: () {
          _search.clear(); setState(() => _results = []);
        }, icon: const Icon(Icons.close_rounded)))),
    const SizedBox(height: 10),
    if (_search.text.trim().isNotEmpty) ...[
      Expanded(child: _searching ? const Center(child: CircularProgressIndicator())
        : _results.isEmpty ? _empty('Ничего не найдено', 'Проверь ID или никнейм пользователя.')
        : ListView.separated(itemCount: _results.length, separatorBuilder: (_,__) => const SizedBox(height: 8),
          itemBuilder: (_,i) {
            final p = _results[i];
            return _personTile(p, subtitle: 'ID ${p['public_id'] ?? '—'}',
              trailing: IconButton(onPressed: () => _sendRequest(p),
                icon: const Icon(Icons.person_add_alt_1_rounded, color: VirilColors.gold)),
              onTap: () => _sendRequest(p));
          })),
    ] else ...[
      Expanded(child: FutureBuilder<List<Map<String,dynamic>>>(
        key: ValueKey('friends$_reload'), future: _friends(),
        builder: (context,snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return _errorState(snapshot.error);
          final rows = snapshot.data ?? [];
          if (rows.isEmpty) return _empty('Пока нет друзей', 'Найди пользователя по уникальному ID или никнейму и отправь заявку.');
          return ListView.separated(itemCount: rows.length, separatorBuilder: (_,__) => const SizedBox(height: 8),
            itemBuilder: (_,i) => _personTile(rows[i], subtitle: 'ID ${rows[i]['public_id'] ?? '—'}',
              trailing: const Icon(Icons.chat_bubble_outline_rounded, color: VirilColors.gold),
              onTap: () => _openChat(rows[i])));
        })),
    ],
  ]);

  Widget _requestsTab() => FutureBuilder<List<Map<String,dynamic>>>(
    key: ValueKey('requests$_reload'), future: _incomingRequests(),
    builder: (context,snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return _errorState(snapshot.error);
      final rows = snapshot.data ?? [];
      if (rows.isEmpty) return _empty('Нет новых заявок', 'Когда кто-нибудь отправит тебе заявку в друзья, она появится здесь.');
      return ListView.separated(itemCount: rows.length, separatorBuilder: (_,__) => const SizedBox(height: 8),
        itemBuilder: (_,i) {
          final r = rows[i]; final p = r['profile'] as Map<String,dynamic>;
          return _surface(child: Padding(padding: const EdgeInsets.all(10), child: Column(children: [
            _personTile(p, subtitle: 'Хочет добавить тебя в друзья', trailing: const SizedBox.shrink(), onTap: () {}),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => _respond(r,false), child: Text(context.tr('Отклонить')))),
              const SizedBox(width: 8),
              Expanded(child: FilledButton(onPressed: () => _respond(r,true),
                style: FilledButton.styleFrom(backgroundColor: VirilColors.gold, foregroundColor: VirilColors.black),
                child: Text(context.tr('Принять')))),
            ]),
          ])));
        });
    });

  Widget _personTile(Map<String,dynamic> p, {required String subtitle, required Widget trailing, required VoidCallback onTap}) {
    final name = (p['full_name'] ?? '').toString().trim().isNotEmpty
      ? p['full_name'].toString() : (p['nickname'] ?? 'Пользователь').toString();
    final avatarUrl = (p['avatar_url'] ?? '').toString();
    return _surface(child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      minVerticalPadding: 8,
      leading: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openPublicProfile(p),
        child: CircleAvatar(
          radius: 27,
          backgroundColor: VirilColors.navyLight,
          backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
          child: avatarUrl.isEmpty
            ? Text(name.isEmpty ? 'V' : name[0].toUpperCase(),
                style: const TextStyle(color: VirilColors.chartBlueLight, fontSize: 19, fontWeight: FontWeight.w900))
            : null,
        ),
      ),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: -.2)),
      subtitle: Padding(padding: const EdgeInsets.only(top: 4),
        child: Text('@${p['nickname'] ?? '—'} · $subtitle', maxLines: 2, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: VirilColors.muted, fontSize: 12, height: 1.35))),
      trailing: trailing,
    ));
  }

  Widget _surface({required Widget child}) => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF1C2632), Color(0xFF121923)]),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: VirilColors.line.withValues(alpha: .9)),
      boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 14, offset: Offset(0, 5))],
    ), child: child);
  Widget _empty(String title, String detail) => Center(child: Padding(padding: const EdgeInsets.all(24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 68, height: 68,
        decoration: BoxDecoration(shape: BoxShape.circle, color: VirilColors.navy.withValues(alpha: .55),
          border: Border.all(color: VirilColors.chartBlue.withValues(alpha: .35))),
        child: const Icon(Icons.forum_outlined, size: 31, color: VirilColors.chartBlueLight)),
      const SizedBox(height: 16),
      Text(title, textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
      const SizedBox(height: 8),
      Text(detail, textAlign: TextAlign.center,
        style: const TextStyle(color: VirilColors.muted, fontSize: 13, height: 1.55)),
    ])));
  Widget _errorState(Object? error) => _empty('Не удалось загрузить данные', 'Проверь интернет и попробуй обновить экран.');
}

class _DirectChatScreen extends StatefulWidget {
  const _DirectChatScreen({required this.conversationId, required this.person});
  final String conversationId;
  final Map<String,dynamic> person;
  @override
  State<_DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<_DirectChatScreen> {
  final _controller = TextEditingController();
  bool _sending = false;
  DateTime? _nextSendAt;
  Timer? _cooldownTimer;
  late final Stream<List<Map<String, dynamic>>> _messagesStream;
  SupabaseClient get _db => SupabaseService.client;

  int get _secondsRemaining {
    final next = _nextSendAt;
    if (next == null) return 0;
    final milliseconds = next.difference(DateTime.now()).inMilliseconds;
    return ((milliseconds + 999) ~/ 1000).clamp(0, 30).toInt();
  }

  @override
  void initState() {
    super.initState();
    // Keep one stream for the lifetime of this chat. Rebuilding the countdown
    // must not create a new Supabase subscription every second.
    _messagesStream = _db.from('dm_messages').stream(primaryKey: ['id'])
      .eq('conversation_id', widget.conversationId).order('created_at');
    _loadCooldown();
  }

  Future<void> _loadCooldown() async {
    final user = _db.auth.currentUser;
    if (user == null) return;
    try {
      final row = await _db.from('dm_messages').select('created_at')
          .eq('conversation_id', widget.conversationId)
          .eq('sender_id', user.id)
          .order('created_at', ascending: false).limit(1).maybeSingle();
      if (!mounted || row == null) return;
      _startCooldown(DateTime.parse(row['created_at'].toString()));
    } catch (_) {
      // The database trigger remains authoritative if cooldown history cannot be loaded.
    }
  }

  void _startCooldown(DateTime sentAt) {
    _nextSendAt = sentAt.add(const Duration(seconds: 30));
    _cooldownTimer?.cancel();
    if (mounted) setState(() {});
    if (_secondsRemaining == 0) return;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      // Rebuild once more when the countdown reaches zero, otherwise the UI
      // remains visually stuck at "1 sec." even though sending is unlocked.
      final remaining = _secondsRemaining;
      setState(() {});
      if (remaining == 0) timer.cancel();
    });
  }

  Future<void> _openProfile() async {
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => PublicProfileScreen(person: widget.person),
    ));
  }

  @override
  void dispose() { _cooldownTimer?.cancel(); _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final name = (widget.person['full_name'] ?? widget.person['nickname'] ?? 'Пользователь').toString();
    final avatarUrl = (widget.person['avatar_url'] ?? '').toString();
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        titleSpacing: 4,
        title: Row(children: [
          CircleAvatar(radius: 21, backgroundColor: VirilColors.navyLight,
            backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
            child: avatarUrl.isEmpty ? Text(name.isEmpty ? 'V' : name[0].toUpperCase(),
              style: const TextStyle(color: VirilColors.chartBlueLight, fontWeight: FontWeight.w900)) : null),
          const SizedBox(width: 11),
          Expanded(child: InkWell(
            onTap: _openProfile,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                Text('@${widget.person['nickname'] ?? ''}  ·  ЛИЧНЫЙ ДИАЛОГ',
                  style: const TextStyle(fontSize: 10, letterSpacing: .5, color: VirilColors.muted)),
              ]),
            ),
          )),
        ]),
      ),
      body: Column(children: [
        Expanded(child: StreamBuilder<List<Map<String,dynamic>>>(stream: _messagesStream,
          builder: (context,snapshot) {
            if (snapshot.hasError) return Center(child: Text(context.tr('Не удалось загрузить сообщения.')));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final messages = snapshot.data!;
            if (messages.isEmpty) return _chatEmpty(name);
            return ListView.builder(reverse: false, padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
              itemCount: messages.length,
              itemBuilder: (_,i) {
                final m = messages[i]; final mine = m['sender_id'] == _db.auth.currentUser?.id;
                return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
                    margin: const EdgeInsets.only(bottom: 11),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: mine
                        ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [Color(0xFF233F5D), Color(0xFF172B40)])
                        : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [Color(0xFF252F3B), Color(0xFF19222D)]),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(19), topRight: const Radius.circular(19),
                        bottomLeft: Radius.circular(mine ? 19 : 5), bottomRight: Radius.circular(mine ? 5 : 19)),
                      border: Border.all(color: mine
                        ? VirilColors.chartBlue.withValues(alpha: .36) : VirilColors.line),
                    ),
                    child: Text(m['body'].toString(),
                      style: const TextStyle(fontSize: 15, height: 1.45, color: VirilColors.text)),
                  ));
              });
          })),
        SafeArea(top: false, child: Container(
          padding: const EdgeInsets.fromLTRB(13, 10, 13, 12),
          decoration: BoxDecoration(color: VirilColors.voidBlack.withValues(alpha: .94),
            border: Border(top: BorderSide(color: VirilColors.line.withValues(alpha: .8)))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: TextField(
              controller: _controller, minLines: 1, maxLines: 2,
              maxLength: 30,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 15, height: 1.4),
              decoration: InputDecoration(
                hintText: 'Написать сообщение…',
                hintStyle: const TextStyle(fontSize: 14, color: VirilColors.subdued),
                helperText: _secondsRemaining > 0
                    ? 'Следующее сообщение через ${_secondsRemaining} сек.'
                    : 'До 30 символов · интервал 30 секунд',
                helperStyle: const TextStyle(color: VirilColors.muted, fontSize: 10),
                counterStyle: const TextStyle(color: VirilColors.subdued, fontSize: 10),
                filled: true, fillColor: VirilColors.stone,
                contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide(color: VirilColors.line)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide(color: VirilColors.line)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: VirilColors.chartBlue, width: 1.3)),
              ),
            )),
            const SizedBox(width: 9),
            SizedBox(width: 50, height: 50, child: IconButton.filled(
              onPressed: (_sending || _secondsRemaining > 0) ? null : _send,
              icon: _sending ? const SizedBox(width: 19, height: 19,
                child: CircularProgressIndicator(strokeWidth: 2, color: VirilColors.black))
                : const Icon(Icons.arrow_upward_rounded, size: 23),
              style: IconButton.styleFrom(backgroundColor: VirilColors.chartBlueLight,
                foregroundColor: VirilColors.voidBlack, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))),
            )),
          ]),
        )),
      ]),
    );
  }

  Widget _chatEmpty(String name) => Center(child: Padding(
    padding: const EdgeInsets.all(28),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 76, height: 76,
        decoration: BoxDecoration(shape: BoxShape.circle, color: VirilColors.navy.withValues(alpha: .55),
          border: Border.all(color: VirilColors.chartBlue.withValues(alpha: .4))),
        child: const Icon(Icons.mark_chat_unread_rounded, size: 34, color: VirilColors.chartBlueLight)),
      const SizedBox(height: 18),
      Text(context.tr('Диалог открыт'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      Text('${context.tr('Напиши первое сообщение — здесь начнётся ваша переписка.').replaceFirst('your', name)}',
        textAlign: TextAlign.center,
        style: const TextStyle(color: VirilColors.muted, fontSize: 14, height: 1.5)),
    ]),
  ));

  Future<void> _send() async {
    final body = _controller.text.trim();
    final user = _db.auth.currentUser;
    if (body.isEmpty || user == null || _sending) return;
    if (body.runes.length > 30) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Сообщение должно содержать не более 30 символов.'))));
      return;
    }
    if (_secondsRemaining > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${context.tr('Подожди ещё')} ${_secondsRemaining} ${context.tr('секунд')} ${context.tr('перед отправкой')}')));
      return;
    }
    setState(() => _sending = true);
    try {
      final inserted = await _db.from('dm_messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': user.id,
        'body': body,
      }).select('created_at').single();
      _controller.clear();
      _startCooldown(DateTime.parse(inserted['created_at'].toString()));
    } catch (error) {
      final text = error.toString();
      final message = text.contains('DM message rate limit')
          ? 'Подожди 30 секунд между сообщениями.'
          : text.contains('DM message too long')
              ? 'Сообщение должно содержать не более 30 символов.'
              : 'Сообщение не отправлено. Проверь подключение.';
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally { if (mounted) setState(() => _sending = false); }
  }
}
