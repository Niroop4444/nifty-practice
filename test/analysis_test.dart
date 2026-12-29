import 'package:flutter_test/flutter_test.dart';
import 'package:nifty_practice/data/practice_record.dart';
import 'package:nifty_practice/domain/models/trade.dart';
import 'package:nifty_practice/features/analysis/practice_analyzer.dart';

void main() {
  test('analysis payload has the day and trades, but no timestamps', () {
    final record = PracticeRecord(
      savedAt: DateTime(2026, 10, 23, 15, 31),
      date: '2026-10-23',
      completed: true,
      trades: const [
        ClosedTrade(
          side: Side.buy,
          lots: 1,
          entryPrice: 22726.25,
          exitPrice: 22716.25,
          entryIndex: 10,
          exitIndex: 14,
          exitReason: ExitReason.stop,
          reason: 'Bounce_off_PDL',
          pnlPoints: -10,
          leg: OptionLeg.callBuy,
        ),
      ],
    );

    final payload = analysisPayload(record);

    expect(payload.keys, unorderedEquals(['date', 'completed', 'trades']));
    expect(payload['date'], '2026-10-23');
    expect(payload['completed'], true);
    final trades = payload['trades'] as List;
    expect(trades, hasLength(1));
    expect((trades.first as Map)['reason'], 'Bounce_off_PDL');
    expect((trades.first as Map)['leg'], 'callBuy');
  });
}
