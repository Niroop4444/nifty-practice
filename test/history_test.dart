import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:nifty_practice/data/practice_record.dart';
import 'package:nifty_practice/data/practice_store.dart';
import 'package:nifty_practice/domain/models/trade.dart';

ClosedTrade trade({double pnl = 10, OptionLeg? leg = OptionLeg.putBuy}) =>
    ClosedTrade(
      side: Side.sell,
      lots: 2,
      entryPrice: 22600.5,
      exitPrice: 22590.5,
      entryIndex: 3,
      exitIndex: 9,
      exitReason: ExitReason.target,
      reason: 'Rejected at PDH',
      pnlPoints: pnl,
      leg: leg,
    );

void main() {
  test('practice record survives a JSON round trip', () {
    final original = PracticeRecord(
      savedAt: DateTime(2026, 12, 29, 10, 15),
      date: '2026-10-26',
      completed: true,
      trades: [trade(), trade(pnl: -5, leg: null)],
    );

    final back = PracticeRecord.fromJson(original.toJson());

    expect(back.date, '2026-10-26');
    expect(back.completed, isTrue);
    expect(back.trades.length, 2);
    expect(back.trades.first.leg, OptionLeg.putBuy);
    expect(back.trades.first.side, Side.sell);
    expect(back.trades.first.exitReason, ExitReason.target);
    expect(back.trades.first.reason, 'Rejected at PDH');
    expect(back.trades.last.leg, isNull);
    expect(back.totalPoints, 5);
    expect(back.totalRupees, 10 * 2 * 75 + -5 * 2 * 75);
  });

  group('PracticeStore', () {
    late Box<String> box;
    late Directory dir;

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('nifty_hive_test');
      Hive.init(dir.path);
      box = await Hive.openBox<String>('practice_days_test');
    });

    tearDown(() async {
      await box.deleteFromDisk();
      await Hive.close();
      dir.deleteSync(recursive: true);
    });

    test('saves and returns days newest first', () async {
      final store = PracticeStore(box);
      await store.save(
        PracticeRecord(
          savedAt: DateTime(2026, 12, 29, 9, 0),
          date: '2026-10-01',
          completed: true,
          trades: [trade()],
        ),
      );
      await store.save(
        PracticeRecord(
          savedAt: DateTime(2026, 12, 29, 11, 0),
          date: '2026-10-02',
          completed: false,
          trades: const [],
        ),
      );

      final all = store.all();
      expect(all.length, 2);
      expect(all.first.date, '2026-10-02');
      expect(all.first.completed, isFalse);
      expect(all.last.trades.single.pnlPoints, 10);
    });
  });
}
