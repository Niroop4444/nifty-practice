import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:nifty_practice/data/candle_repository.dart';
import 'package:nifty_practice/data/practice_store.dart';
import 'package:nifty_practice/domain/models/candle.dart';
import 'package:nifty_practice/features/practice/practice_controller.dart';

/// Stands in for the real tick stream. Each call records its interval and hands
/// back a controller the test drives by hand, one tick per [tick] call.
class FakeTicker {
  final List<Duration> intervals = [];
  final List<StreamController<void>> _controllers = [];

  Stream<void> call(Duration interval) {
    intervals.add(interval);
    final controller = StreamController<void>(sync: true);
    _controllers.add(controller);
    return controller.stream;
  }

  /// Sends one tick to the most recently started stream.
  void tick() => _controllers.last.add(null);

  /// True while the most recently started stream still has a listener.
  bool get latestListened =>
      _controllers.isNotEmpty && _controllers.last.hasListener;
}

/// Three short days of four candles each. A day finishes on the fourth tick.
List<TradingDay> fakeDays() => [
  for (var d = 1; d <= 3; d++)
    TradingDay(
      date: '2026-10-0$d',
      candles: [
        for (var i = 0; i < 4; i++)
          Candle(
            time: DateTime(2026, 10, d, 9, 15).add(Duration(minutes: 5 * i)),
            open: 100,
            high: 101,
            low: 99,
            close: 100,
          ),
      ],
    ),
];

void main() {
  late Directory dir;
  late Box<String> box;
  late PracticeStore store;
  late FakeTicker ticker;
  late ProviderContainer container;
  var disposed = false;

  void disposeContainer() {
    if (disposed) return;
    disposed = true;
    container.dispose();
  }

  PracticeController controller() =>
      container.read(practiceControllerProvider.notifier);
  PracticeSnapshot snapshot() => container.read(practiceControllerProvider);

  /// Waits for the Hive write that a save starts without awaiting.
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('nifty_replay_test');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('replay_test');
    store = PracticeStore(box);
    ticker = FakeTicker();
    container = ProviderContainer(
      overrides: [
        practiceStoreProvider.overrideWithValue(store),
        replayTickerProvider.overrideWithValue(ticker.call),
      ],
    );
    disposed = false;
    controller().start(fakeDays(), random: Random(1));
  });

  tearDown(() async {
    disposeContainer();
    await box.deleteFromDisk();
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  test(
    'play starts ticking at the 1x interval and each tick shows one candle',
    () {
      controller().play();

      expect(snapshot().playing, isTrue);
      expect(ticker.intervals, [const Duration(seconds: 5)]);
      expect(snapshot().cursor, 0);

      ticker.tick();
      expect(snapshot().cursor, 1);
      ticker.tick();
      expect(snapshot().cursor, 2);
    },
  );

  test('play does nothing extra when already playing', () {
    controller().play();
    controller().play();

    expect(ticker.intervals, hasLength(1));
  });

  test('pause stops the ticks; a later play waits one full interval again', () {
    controller().play();
    ticker.tick();
    controller().pause();

    expect(snapshot().playing, isFalse);
    expect(ticker.latestListened, isFalse);
    expect(snapshot().cursor, 1);

    controller().play();
    expect(ticker.intervals, hasLength(2));
    expect(snapshot().cursor, 1, reason: 'no tick is queued on resume');
    ticker.tick();
    expect(snapshot().cursor, 2);
  });

  test('changing speed while playing moves to the new interval at once', () {
    controller().play();
    controller().setSpeed(5);

    expect(ticker.intervals.last, const Duration(seconds: 1));
    expect(ticker.intervals, hasLength(2));
    expect(snapshot().playing, isTrue);
    expect(
      snapshot().cursor,
      0,
      reason: 'changing speed does not move the replay',
    );
  });

  test('changing speed while paused does not start the ticks', () {
    controller().play();
    controller().pause();
    controller().setSpeed(2);

    expect(ticker.intervals, hasLength(1));
    expect(snapshot().playing, isFalse);
    expect(snapshot().speed, 2);

    controller().play();
    expect(ticker.intervals.last, const Duration(seconds: 3));
  });

  test(
    'step button while paused moves one candle and does not start playing',
    () {
      controller().pause();
      controller().step();

      expect(snapshot().cursor, 1);
      expect(snapshot().playing, isFalse);
      expect(ticker.intervals, isEmpty);
    },
  );

  test('finishing the day stops the ticks and saves exactly once', () async {
    controller().play();
    for (var i = 0; i < 4; i++) {
      ticker.tick();
    }
    await settle();

    expect(snapshot().finished, isTrue);
    expect(snapshot().playing, isFalse);
    expect(ticker.latestListened, isFalse);
    expect(store.all(), hasLength(1));

    // Leaving after the day ended, and any further play, must not save again.
    await controller().leave();
    controller().play();
    await settle();
    expect(store.all(), hasLength(1));
  });

  test(
    'leaving mid-day stops the ticks and saves the partial day once',
    () async {
      controller().play();
      ticker.tick();

      await controller().leave();
      await settle();

      expect(ticker.latestListened, isFalse);
      expect(store.all(), hasLength(1));
      expect(store.all().single.completed, isFalse);

      await controller().leave();
      await settle();
      expect(store.all(), hasLength(1));
    },
  );

  test('reset while playing stops the ticks', () {
    controller().play();
    controller().resetSession();

    expect(ticker.latestListened, isFalse);
    expect(snapshot().playing, isFalse);
  });

  test('disposing the provider cancels the tick stream', () {
    controller().play();
    expect(ticker.latestListened, isTrue);

    disposeContainer();

    expect(ticker.latestListened, isFalse);
  });
}
