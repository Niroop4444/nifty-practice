import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../data/candle_repository.dart';
import '../../data/practice_record.dart';
import '../../data/practice_store.dart';
import '../../domain/engine/day_picker.dart';
import '../../domain/engine/practice_context.dart';
import '../../domain/engine/replay_engine.dart';
import '../../domain/models/trade.dart';

/// Immutable view of the practice session, read by the UI.
class PracticeSnapshot {
  const PracticeSnapshot({
    this.context,
    this.date,
    this.cursor = 0,
    this.pending,
    this.open,
    this.closed = const [],
    this.finished = false,
    this.unrealizedPoints,
    this.realizedPoints = 0,
    this.playing = false,
    this.speed = 1,
    this.market = Market.nifty,
  });

  /// Market being practised. Rupee amounts are shown only for Nifty.
  final Market market;

  final PracticeDayContext? context;

  /// Set only once the day has finished, so the date stays hidden during practice.
  final String? date;

  /// Index into today's candles of the latest visible candle.
  final int cursor;
  final OrderRequest? pending;
  final OpenPosition? open;
  final List<ClosedTrade> closed;
  final bool finished;
  final double? unrealizedPoints;
  final double realizedPoints;
  final bool playing;
  final int speed;

  bool get canPlaceOrder =>
      context != null &&
      !finished &&
      pending == null &&
      open == null &&
      cursor < context!.today.length - 1;
}

class PracticeController extends Notifier<PracticeSnapshot> {
  ReplayEngine? _engine;
  PracticeDayContext? _context;
  String? _date;
  Market _market = Market.nifty;
  Timer? _timer;
  bool _playing = false;
  int _speed = 1;
  bool _saved = false;

  @override
  PracticeSnapshot build() {
    ref.onDispose(() => _timer?.cancel());
    return const PracticeSnapshot();
  }

  /// Saves the current day to history, once. Skipped if the user never moved the replay.
  Future<void> _persist() async {
    final e = _engine;
    final date = _date;
    if (e == null || date == null || _saved) return;
    if (e.cursor == 0 && e.closedTrades.isEmpty) return;
    _saved = true;
    await ref
        .read(practiceStoreProvider)
        .save(
          PracticeRecord(
            savedAt: DateTime.now(),
            date: date,
            completed: e.isFinished,
            trades: e.closedTrades,
            market: _market.name,
          ),
        );
  }

  /// Called when the user leaves the screen: stops the replay and saves the day.
  /// Does not change provider state, because it runs while the widget tree is being disposed.
  Future<void> leave() {
    _playing = false;
    _timer?.cancel();
    _timer = null;
    return _persist();
  }

  /// Starts a new practice day picked at random. Any previous session is saved first.
  void start(List<TradingDay> days, {Random? random}) {
    _persist();
    _timer?.cancel();
    _timer = null;
    _playing = false;
    _speed = 1;
    _saved = false;

    final index = pickPracticeDayIndex(days.length, random: random);
    _context = buildPracticeContext([for (final d in days) d.candles], index);
    _date = days[index].date;
    _market = ref.read(marketProvider);
    _engine = ReplayEngine(_context!.today);
    state = _snapshot();
  }

  PracticeSnapshot _snapshot() {
    final e = _engine!;
    return PracticeSnapshot(
      context: _context,
      date: e.isFinished ? _date : null,
      cursor: e.cursor,
      pending: e.pendingOrder,
      open: e.openPosition,
      closed: e.closedTrades,
      finished: e.isFinished,
      unrealizedPoints: e.unrealizedPoints,
      realizedPoints: e.realizedPoints,
      playing: _playing,
      speed: _speed,
      market: _market,
    );
  }

  void play() {
    final e = _engine;
    if (e == null || e.isFinished) return;
    _playing = true;
    _restartTimer();
    state = _snapshot();
  }

  void pause() {
    _playing = false;
    _timer?.cancel();
    _timer = null;
    if (_engine != null) state = _snapshot();
  }

  void setSpeed(int speed) {
    _speed = speed;
    if (_playing) _restartTimer();
    if (_engine != null) state = _snapshot();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(
      Duration(milliseconds: kReplayMsPerCandle[_speed] ?? 5000),
      (_) => step(),
    );
  }

  void step() {
    final e = _engine;
    if (e == null) return;
    e.step();
    if (e.isFinished) {
      _playing = false;
      _timer?.cancel();
      _timer = null;
      _persist();
    }
    state = _snapshot();
  }

  /// Returns an error message, or null if the order was queued.
  String? placeOrder(OrderRequest order) {
    final e = _engine;
    if (e == null) return 'Practice has not started.';
    try {
      e.placeOrder(order);
    } on StateError catch (err) {
      return err.message;
    } on ArgumentError catch (err) {
      return '${err.message}';
    }
    state = _snapshot();
    return null;
  }

  /// Drops the session in memory, so the next start picks a fresh day.
  /// Days already saved are not deleted.
  void resetSession() {
    _timer?.cancel();
    _timer = null;
    _engine = null;
    _context = null;
    _date = null;
    _playing = false;
    _speed = 1;
    _saved = false;
    state = const PracticeSnapshot();
  }

  void exitNow() {
    final e = _engine;
    if (e == null) return;
    e.exitNow();
    state = _snapshot();
  }
}

final practiceControllerProvider =
    NotifierProvider<PracticeController, PracticeSnapshot>(
      PracticeController.new,
    );
