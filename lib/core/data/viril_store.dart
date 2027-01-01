import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/viril_task.dart';
import '../../features/profile/data/season_league_service.dart';

class VirilStore extends ChangeNotifier {
  VirilStore._();
  static final VirilStore instance = VirilStore._();
  static const _tasksKey = 'viril.tasks.v1';
  static const _xpKey = 'viril.xp.v1';
  static const _habitRewardsKey = 'viril.habit_rewards.v1';
  static const _activeDaysKey = 'viril.active_days.v1';
  static const _dailyXpKey = 'viril.daily_xp.v1';
  static const _journalKey = 'viril.journal.v1';
  static const _gratitudeKey = 'viril.gratitude.v1';
  static const _vcoinKey = 'viril.vcoin.v1';
  static const _coinRewardedTasksKey = 'viril.vcoin_rewarded_tasks.v1';
  static const _purchasedItemsKey = 'viril.store_purchases.v1';
  static const _winterEnabledKey = 'viril.winter_theme_enabled.v1';
  static const winterThemeItemId = 'winter_snow_theme';
  static const _achievementRewardsKey = 'viril.achievement_rewards.v1';
  static const _achievementRewardDayKey = 'viril.achievement_reward_day.v1';
  static const _developmentEnergyKey = 'viril.development_energy.v1';
  static const _developmentSessionsKey = 'viril.development_sessions.v1';
  SharedPreferences? _preferences;
  List<VirilTask> _tasks = [];
  int _xp = 0;
  int _vcoins = 0;
  final Set<String> _coinRewardedTasks = <String>{};
  final Set<String> _purchasedItems = <String>{};
  final Set<String> _habitRewards = <String>{};
  final Set<String> _achievementRewards = <String>{};
  String? _lastAchievementRewardDay;
  final Set<String> _activeDays = <String>{};
  final Map<String, int> _dailyXp = <String, int>{};
  final List<Map<String, String>> _journalEntries = [];
  final List<Map<String, String>> _gratitudeEntries = [];
  final Map<String, int> _developmentEnergy = {'Физическое': 0, 'Ментальное': 0, 'Интеллект': 0, 'Духовное': 0};
  final List<Map<String, dynamic>> _developmentSessions = [];
  bool _winterThemeEnabled = false;
  bool _ready = false;
  List<VirilTask> get tasks => List.unmodifiable(_tasks);
  List<VirilTask> dailyTasksFor(DateTime date) {
    final key = dayKey(date);
    return _tasks.where((task) => task.period == 'day' && task.dayKey == key).toList();
  }
  List<VirilTask> tasksForDay(DateTime date) => dailyTasksFor(date);
  int get xp => _xp;
  int get vcoins => _vcoins;
  Future<void> addVcoins(int amount) async {
    if (amount <= 0) return;
    await initialize();
    _vcoins = (_vcoins + amount).clamp(0, 999999).toInt();
    await _preferences?.setInt(_vcoinKey, _vcoins);
    notifyListeners();
  }
  bool ownsStoreItem(String id) => _purchasedItems.contains(id);
  bool get ownsWinterTheme => ownsStoreItem(winterThemeItemId);
  bool get winterThemeEnabled => ownsWinterTheme && _winterThemeEnabled;
  Future<void> setWinterThemeEnabled(bool enabled) async {
    await initialize();
    if (!ownsWinterTheme) return;
    _winterThemeEnabled = enabled;
    await _preferences?.setBool(_winterEnabledKey, enabled);
    notifyListeners();
  }
  int get purchasedItemsCount => _purchasedItems.length;
  Set<String> get earnedAchievements => Set.unmodifiable(_achievementRewards);
  static const developmentDomains = ['Физическое', 'Ментальное', 'Интеллект', 'Духовное'];
  int developmentEnergy(String domain) => _developmentEnergy[domain] ?? 0;
  bool hasCompletedDevelopmentToday(String domain) {
    final today = dayKey(DateTime.now());
    return _developmentSessions.any((entry) {
      if (entry['domain'] != domain) return false;
      final date = DateTime.tryParse(entry['completedAt']?.toString() ?? '');
      if (date == null || dayKey(date) != today) return false;
      final isTimed = entry['requiresTimer'] == true ||
          (!entry.containsKey('requiresTimer') && ((entry['durationMinutes'] as num?)?.toInt() ?? 0) > 0);
      return !isTimed;
    });
  }
  bool hasCompletedDevelopmentPracticeToday(String domain, String practiceId) {
    final today = dayKey(DateTime.now());
    return _developmentSessions.any((entry) {
      if (entry['domain'] != domain || entry['practiceId'] != practiceId) return false;
      final date = DateTime.tryParse(entry['completedAt']?.toString() ?? '');
      return date != null && dayKey(date) == today;
    });
  }
  int developmentLevel(String domain) => ((developmentEnergy(domain) ~/ 10) + 1).clamp(1, 100).toInt();
  int developmentLevelProgress(String domain) => developmentLevel(domain) >= 100 ? 10 : developmentEnergy(domain) % 10;
  List<Map<String, dynamic>> get developmentSessions => List.unmodifiable(_developmentSessions);
  int developmentSessionsCount(String domain, {int days = 7}) {
    final since = DateTime.now().subtract(Duration(days: days));
    return _developmentSessions.where((entry) => entry['domain'] == domain && DateTime.tryParse(entry['completedAt']?.toString() ?? '')?.isAfter(since) == true).length;
  }
  int developmentMinutes(String domain, {int days = 7}) {
    final since = DateTime.now().subtract(Duration(days: days));
    return _developmentSessions.where((entry) => entry['domain'] == domain && DateTime.tryParse(entry['completedAt']?.toString() ?? '')?.isAfter(since) == true).fold<int>(0, (sum, entry) => sum + ((entry['durationMinutes'] as num?)?.toInt() ?? 0));
  }
  int developmentActiveDays(String domain, {int days = 7}) {
    final since = DateTime.now().subtract(Duration(days: days));
    return _developmentSessions.where((entry) => entry['domain'] == domain).map((entry) => DateTime.tryParse(entry['completedAt']?.toString() ?? '')).whereType<DateTime>().where((date) => date.isAfter(since)).map(dayKey).toSet().length;
  }
  Future<bool> awardDevelopmentEnergy({
    required String domain,
    required String practiceId,
    String? practiceTitle,
    required int energy,
    required int durationMinutes,
    bool requiresTimer = true,
  }) async {
    await initialize();
    if (!developmentDomains.contains(domain) || practiceId.trim().isEmpty || energy != 1 || durationMinutes < 0) return false;
    final today = dayKey(DateTime.now());
    if (!requiresTimer && hasCompletedDevelopmentToday(domain)) return false;
    final rewardKey = requiresTimer
        ? '$domain:$today:timed:$practiceId:${DateTime.now().microsecondsSinceEpoch}'
        : '$domain:$today:untimed';
    _developmentEnergy[domain] = ((_developmentEnergy[domain] ?? 0) + 1).clamp(0, 999999).toInt();
    _developmentSessions.insert(0, {
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'rewardKey': rewardKey,
      'practiceId': practiceId,
      'title': practiceTitle ?? practiceId,
      'domain': domain,
      'energy': 1,
      'durationMinutes': durationMinutes,
      'requiresTimer': requiresTimer,
      'completedAt': DateTime.now().toIso8601String(),
    });
    await _preferences?.setString(_developmentEnergyKey, jsonEncode(_developmentEnergy));
    await _preferences?.setString(_developmentSessionsKey, jsonEncode(_developmentSessions));
    await _recordActivity();
    notifyListeners();
    return true;
  }

  Future<bool> awardAchievement(String achievementId) async {
    await initialize();
    final id = achievementId.trim();
    if (id.isEmpty || _achievementRewards.contains(id)) return false;
    _achievementRewards.add(id);
    _vcoins = (_vcoins + 1).clamp(0, 999999).toInt();
    await _preferences?.setInt(_vcoinKey, _vcoins);
    await _preferences?.setStringList(_achievementRewardsKey, _achievementRewards.toList()..sort());
    
    notifyListeners();
    return true;
  }
  Future<bool> purchaseStoreItem(String id, int price) async {
    await initialize();
    if (_purchasedItems.contains(id)) return true;
    if (price < 0 || _vcoins < price) return false;
    _vcoins -= price;
    _purchasedItems.add(id);
    await _preferences?.setInt(_vcoinKey, _vcoins);
    await _preferences?.setStringList(_purchasedItemsKey, _purchasedItems.toList());
    await _preferences?.setBool(_winterEnabledKey, _winterThemeEnabled);
    notifyListeners();
    return true;
  }
  int get completedCount => _tasks.where((task) => task.completed).length;
  int get pendingCount => _tasks.where((task) => !task.completed).length;
  bool get isReady => _ready;
  int get level => ((_xp ~/ 100) + 1).clamp(1, 180).toInt();
  int get levelProgress => _xp % 100;
  int get todayXp => xpForDay(DateTime.now());
  int get todayPercent => todayXp.clamp(0, 100).toInt();
  int get activeDaysCount => _activeDays.length;
  int get activeDaysStreak {
    if (_activeDays.isEmpty) return 0;
    var day = DateTime.now();
    if (!_activeDays.contains(dayKey(day))) day = day.subtract(const Duration(days: 1));
    var streak = 0;
    while (_activeDays.contains(dayKey(day))) { streak++; day = day.subtract(const Duration(days: 1)); }
    return streak;
  }
  int get bestActiveDaysStreak {
    if (_activeDays.isEmpty) return 0;
    final days = _activeDays.toList()..sort();
    var best = 0;
    var current = 0;
    DateTime? previous;
    for (final key in days) {
      final day = DateTime.parse(key);
      current = previous != null && day.difference(previous).inDays == 1 ? current + 1 : 1;
      if (current > best) best = current;
      previous = day;
    }
    return best;
  }
  List<DateTime> get recentActiveDays {
    final days = _activeDays.map(DateTime.parse).toList()
      ..sort((a, b) => b.compareTo(a));
    return List.unmodifiable(days.take(7));
  }
  List<Map<String, String>> get journalEntries => List.unmodifiable(_journalEntries);
  List<Map<String, String>> get gratitudeEntries => List.unmodifiable(_gratitudeEntries);
  String dayKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  int xpForDay(DateTime date) => _dailyXp[dayKey(date)] ?? 0;
  int percentForDay(DateTime date) => xpForDay(date).clamp(0, 100);
  int domainLevel(String domain) => _tasks.where((t) => t.completed && t.domain == domain).length.clamp(0, 100).toInt();
  int averagePercent(DateTime start, DateTime end) {
    final days = end.difference(start).inDays + 1;
    if (days <= 0) return 0;
    var total = 0;
    for (var i = 0; i < days; i++) { total += percentForDay(start.add(Duration(days: i))); }
    return (total / days).round();
  }
  List<VirilTask> completedOn(DateTime date) => _tasks.where((task) =>
    task.completed && task.completedAt != null && dayKey(task.completedAt!) == dayKey(date)).toList();
  Future<void> initialize() async {
    if (_ready) return;
    _preferences = await SharedPreferences.getInstance();
    _xp = _preferences!.getInt(_xpKey) ?? 0;
    _vcoins = _preferences!.getInt(_vcoinKey) ?? 0;
    _coinRewardedTasks.addAll(_preferences!.getStringList(_coinRewardedTasksKey) ?? <String>[]);
    _purchasedItems.addAll(_preferences!.getStringList(_purchasedItemsKey) ?? <String>[]);
    _winterThemeEnabled = _preferences!.getBool(_winterEnabledKey) ?? false;
    _habitRewards.addAll(_preferences!.getStringList(_habitRewardsKey) ?? <String>[]);
    _achievementRewards.addAll(_preferences!.getStringList(_achievementRewardsKey) ?? <String>[]);
    _lastAchievementRewardDay = _preferences!.getString(_achievementRewardDayKey);
    _activeDays.addAll(_preferences!.getStringList(_activeDaysKey) ?? <String>[]);
    final rawDaily = _preferences!.getString(_dailyXpKey);
    if (rawDaily != null) {
      try { final decoded = jsonDecode(rawDaily) as Map<String, dynamic>;
        _dailyXp.addAll(decoded.map((key, value) => MapEntry(key, (value as num).toInt())));
      } catch (_) { _dailyXp.clear(); }
    }
    _readEntries(_journalKey, _journalEntries);
    for (final entry in _journalEntries) {
      entry.putIfAbsent('id', () => DateTime.now().microsecondsSinceEpoch.toString());
      entry.putIfAbsent('title', () => '');
      entry.putIfAbsent('mood', () => '');
      entry.putIfAbsent('favorite', () => 'false');
    }
    _readEntries(_gratitudeKey, _gratitudeEntries);
    final rawEnergy = _preferences!.getString(_developmentEnergyKey);
    if (rawEnergy != null) { try { final decoded = jsonDecode(rawEnergy) as Map<String, dynamic>; for (final domain in developmentDomains) { _developmentEnergy[domain] = (decoded[domain] as num?)?.toInt() ?? 0; } } catch (_) {} }
    final rawSessions = _preferences!.getString(_developmentSessionsKey);
    if (rawSessions != null) { try { _developmentSessions.addAll((jsonDecode(rawSessions) as List<dynamic>).whereType<Map>().map((item) => Map<String, dynamic>.from(item))); } catch (_) { _developmentSessions.clear(); } }
    final raw = _preferences!.getString(_tasksKey);
    if (raw != null) {
      try { final decoded = jsonDecode(raw) as List<dynamic>;
        _tasks = decoded.map((item) => VirilTask.fromJson(item as Map<String, dynamic>)).toList();
      } catch (_) { _tasks = []; }
    }
    _ready = true;
    notifyListeners();
  }
  void _readEntries(String key, List<Map<String, String>> target) {
    final raw = _preferences?.getString(key);
    if (raw == null) return;
    try { final decoded = jsonDecode(raw) as List<dynamic>;
      target.addAll(decoded.map((item) => Map<String, String>.from(item as Map)));
    } catch (_) { target.clear(); }
  }
  Future<void> _recordActivity({int xpDelta = 0, DateTime? date}) async {
    await initialize();
    final day = date ?? DateTime.now();
    final key = dayKey(day);
    _activeDays.add(key);
    if (xpDelta != 0) _dailyXp[key] = ((_dailyXp[key] ?? 0) + xpDelta).clamp(0, 999999).toInt();
    await _preferences?.setStringList(_activeDaysKey, _activeDays.toList()..sort());
    await _preferences?.setString(_dailyXpKey, jsonEncode(_dailyXp));
  }
  Future<void> addTask(String title, String domain, {String period = 'day', int xpReward = 5, bool isPriority = false, DateTime? plannedStartAt, DateTime? plannedEndAt}) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;
    await initialize();
    final now = DateTime.now();
    if (isPriority) {
      _tasks = _tasks.map((task) => task.copyWith(isPriority: false)).toList();
    }
    _tasks = [VirilTask(id: now.microsecondsSinceEpoch.toString(), title: cleanTitle,
      domain: domain, createdAt: now, period: period, xpReward: xpReward, isPriority: isPriority,
      plannedStartAt: plannedStartAt, plannedEndAt: plannedEndAt), ..._tasks];
    await _saveTasks(); notifyListeners();
  }
  Future<void> setPriorityTask(String id) async {
    await initialize();
    final index = _tasks.indexWhere((task) => task.id == id);
    if (index < 0) return;
    final makePriority = !_tasks[index].isPriority;
    _tasks = _tasks.map((task) => task.copyWith(
      isPriority: makePriority && task.id == id,
    )).toList();
    notifyListeners();
    await _saveTasks();
  }
  Future<void> toggleTask(String id) async {
    await initialize();
    final index = _tasks.indexWhere((task) => task.id == id);
    if (index < 0) return;
    final task = _tasks[index];
    if (task.completed) {
      final completedAt = task.completedAt ?? DateTime.now();
      _tasks[index] = task.copyWith(completed: false, clearCompletedAt: true);
      _xp = (_xp - task.xpReward).clamp(0, 999999).toInt();
      await _recordActivity(xpDelta: -task.xpReward, date: completedAt);
    } else {
      final completedAt = DateTime.now();
      _tasks[index] = task.copyWith(completed: true, completedAt: completedAt);
      _xp = (_xp + task.xpReward).clamp(0, 999999).toInt();
      await _recordActivity(xpDelta: task.xpReward, date: completedAt);
    }
    await _saveTasks(); await _preferences?.setInt(_xpKey, _xp); notifyListeners();
    await SeasonLeagueService.recordEvent(
      eventKey: 'task:$id', xp: task.xpReward, isActive: !task.completed,
    );
  }
  Future<void> saveJournalEntry(String text, {String title = '', String mood = '', bool favorite = false}) async {
    final value = text.trim(); if (value.isEmpty) return;
    await initialize();
    final now = DateTime.now().toIso8601String();
    _journalEntries.insert(0, {
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'title': title.trim(),
      'text': value,
      'mood': mood,
      'favorite': favorite ? 'true' : 'false',
      'createdAt': now,
      'updatedAt': now,
    });
    await _saveEntries(_journalKey, _journalEntries); await _recordActivity(); notifyListeners();
  }

  Future<void> updateJournalEntry(Map<String, String> entry) async {
    await initialize();
    final id = entry['id'];
    final index = id == null ? -1 : _journalEntries.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    _journalEntries[index] = {
      ..._journalEntries[index],
      ...entry,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    await _saveEntries(_journalKey, _journalEntries);
    notifyListeners();
  }

  Future<void> deleteJournalEntry(String id) async {
    await initialize();
    _journalEntries.removeWhere((entry) => entry['id'] == id);
    await _saveEntries(_journalKey, _journalEntries);
    notifyListeners();
  }
  Future<void> saveGratitude(String text) async {
    final value = text.trim(); if (value.isEmpty) return;
    await initialize(); _gratitudeEntries.insert(0, {'text': value, 'createdAt': DateTime.now().toIso8601String()});
    await _saveEntries(_gratitudeKey, _gratitudeEntries); await _recordActivity(); notifyListeners();
  }
  Future<void> _saveEntries(String key, List<Map<String, String>> entries) async {
    await _preferences?.setString(key, jsonEncode(entries));
  }
  Future<bool> awardHabitXp(String habitId, String dayKey) async {
    await initialize();
    final rewardKey = '$habitId:$dayKey'; if (!_habitRewards.add(rewardKey)) return false;
    _xp = (_xp + 5).clamp(0, 999999).toInt();
    final parts = dayKey.split('-').map(int.parse).toList();
    final date = DateTime(parts[0], parts[1], parts[2]);
    await _preferences?.setStringList(_habitRewardsKey, _habitRewards.toList());
    await _preferences?.setInt(_xpKey, _xp);
    await _recordActivity(xpDelta: 5, date: date); notifyListeners();
    await SeasonLeagueService.recordEvent(
      eventKey: 'habit:$habitId:$dayKey', xp: 5, isActive: true,
    );
    return true;
  }
  Future<void> removeTask(String id) async {
    await initialize(); _tasks.removeWhere((task) => task.id == id);
    await _saveTasks(); notifyListeners();
  }
  Future<void> _saveTasks() async {
    await _preferences?.setString(_tasksKey, jsonEncode(_tasks.map((task) => task.toJson()).toList()));
  }

  Map<String, dynamic> exportSnapshot() => {
    'xp': _xp,
    'vcoins': _vcoins,
    'tasks': _tasks.map((task) => task.toJson()).toList(),
    'coinRewardedTasks': _coinRewardedTasks.toList(),
    'purchasedItems': _purchasedItems.toList(),
    'winterThemeEnabled': _winterThemeEnabled,
    'habitRewards': _habitRewards.toList(),
    'achievementRewards': _achievementRewards.toList(),
    'achievementRewardDay': _lastAchievementRewardDay,
    'activeDays': _activeDays.toList(),
    'dailyXp': _dailyXp,
    'journalEntries': _journalEntries,
    'gratitudeEntries': _gratitudeEntries,
    'developmentEnergy': _developmentEnergy,
    'developmentSessions': _developmentSessions,
  };

  Future<void> importSnapshot(Map<String, dynamic> data) async {
    await initialize();
    _xp = (data['xp'] as num?)?.toInt() ?? 0;
    _vcoins = (data['vcoins'] as num?)?.toInt() ?? 0;
    _tasks = (data['tasks'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(VirilTask.fromJson).toList();
    _coinRewardedTasks
      ..clear()
      ..addAll((data['coinRewardedTasks'] as List<dynamic>? ?? []).whereType<String>());
    _purchasedItems
      ..clear()
      ..addAll((data['purchasedItems'] as List<dynamic>? ?? []).whereType<String>());
    _winterThemeEnabled = data['winterThemeEnabled'] == true && _purchasedItems.contains(winterThemeItemId);
    _habitRewards
      ..clear()
      ..addAll((data['habitRewards'] as List<dynamic>? ?? []).whereType<String>());
    _achievementRewards
      ..clear()
      ..addAll((data['achievementRewards'] as List<dynamic>? ?? []).whereType<String>());
    _lastAchievementRewardDay = data['achievementRewardDay'] as String?;
    _activeDays
      ..clear()
      ..addAll((data['activeDays'] as List<dynamic>? ?? []).whereType<String>());
    _dailyXp
      ..clear()
      ..addAll((data['dailyXp'] as Map<String, dynamic>? ?? {}).map(
        (key, value) => MapEntry(key, (value as num).toInt()),
      ));
    _journalEntries
      ..clear()
      ..addAll((data['journalEntries'] as List<dynamic>? ?? [])
          .whereType<Map>().map((item) => Map<String, String>.from(item)));
    _gratitudeEntries
      ..clear()
      ..addAll((data['gratitudeEntries'] as List<dynamic>? ?? [])
          .whereType<Map>().map((item) => Map<String, String>.from(item)));
    _developmentEnergy
      ..clear()
      ..addAll({'Физическое': 0, 'Ментальное': 0, 'Интеллект': 0, 'Духовное': 0})
      ..addAll((data['developmentEnergy'] as Map<String, dynamic>? ?? {}).map((key, value) => MapEntry(key, (value as num).toInt())));
    _developmentSessions
      ..clear()
      ..addAll((data['developmentSessions'] as List<dynamic>? ?? []).whereType<Map>().map((item) => Map<String, dynamic>.from(item)));

    await _preferences?.setInt(_xpKey, _xp);
    await _preferences?.setInt(_vcoinKey, _vcoins);
    await _saveTasks();
    await _preferences?.setStringList(_coinRewardedTasksKey, _coinRewardedTasks.toList());
    await _preferences?.setStringList(_purchasedItemsKey, _purchasedItems.toList());
    await _preferences?.setStringList(_habitRewardsKey, _habitRewards.toList());
    await _preferences?.setStringList(_activeDaysKey, _activeDays.toList());
    if (_lastAchievementRewardDay == null) {
      await _preferences?.remove(_achievementRewardDayKey);
    } else {
      await _preferences?.setString(_achievementRewardDayKey, _lastAchievementRewardDay!);
    }
    await _preferences?.setString(_dailyXpKey, jsonEncode(_dailyXp));
    await _saveEntries(_journalKey, _journalEntries);
    await _saveEntries(_gratitudeKey, _gratitudeEntries);
    await _preferences?.setString(_developmentEnergyKey, jsonEncode(_developmentEnergy));
    await _preferences?.setString(_developmentSessionsKey, jsonEncode(_developmentSessions));
    notifyListeners();
  }

  Future<void> resetProgress() async {
    await initialize();
    _tasks.clear(); _xp = 0; _vcoins = 0; _coinRewardedTasks.clear();
    _purchasedItems.clear(); _winterThemeEnabled = false; _habitRewards.clear(); _achievementRewards.clear(); _activeDays.clear();
    _lastAchievementRewardDay = null;
    _dailyXp.clear(); _journalEntries.clear(); _gratitudeEntries.clear();
    _developmentEnergy.updateAll((key, value) => 0); _developmentSessions.clear();
    for (final key in [_tasksKey, _xpKey, _habitRewardsKey, _activeDaysKey, _dailyXpKey, _journalKey, _gratitudeKey, _vcoinKey, _coinRewardedTasksKey, _purchasedItemsKey, _winterEnabledKey, _achievementRewardsKey, _achievementRewardDayKey, _developmentEnergyKey, _developmentSessionsKey]) {
      await _preferences?.remove(key);
    }
    notifyListeners();
  }
}
