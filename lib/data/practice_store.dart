import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import 'practice_record.dart';

/// Saves practice days to a Hive box as JSON, one entry per saved day.
class PracticeStore {
  PracticeStore(this._box);

  final Box<String> _box;

  Future<void> save(PracticeRecord record) =>
      _box.put(record.savedAt.toIso8601String(), jsonEncode(record.toJson()));

  /// Key holding the time the stats were last restarted. Not a practice day.
  static const _statsSinceKey = '_stats_since';

  /// All saved days, newest first.
  List<PracticeRecord> all() {
    final records = [
      for (final key in _box.keys)
        if (key != _statsSinceKey)
          PracticeRecord.fromJson(
            jsonDecode(_box.get(key)!) as Map<String, dynamic>,
          ),
    ]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return records;
  }

  /// Saved days counted in the stats: those saved since the last stats restart.
  List<PracticeRecord> statsRecords() {
    final since = statsSince();
    if (since == null) return all();
    return all().where((r) => !r.savedAt.isBefore(since)).toList();
  }

  DateTime? statsSince() {
    final raw = _box.get(_statsSinceKey);
    return raw == null ? null : DateTime.parse(raw);
  }

  /// Restarts the stats from zero. Old days stay in the history.
  Future<void> restartStats() =>
      _box.put(_statsSinceKey, DateTime.now().toIso8601String());

  /// Deletes every saved day and the stats marker.
  Future<void> deleteAll() async {
    await _box.clear();
  }
}

/// Overridden in main.dart with the opened Hive box.
final practiceStoreProvider = Provider<PracticeStore>(
  (ref) => throw UnimplementedError('Override practiceStoreProvider in main.'),
);
