import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../data/candle_repository.dart';
import 'practice_controller.dart';
import 'widgets/candle_chart.dart';
import 'widgets/order_panel.dart';
import 'widgets/replay_controls.dart';
import 'widgets/trade_panel.dart';

class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(tradingDaysProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Start trading')),
      body: days.when(
        data: (d) => _PracticeBody(days: d),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load data: $e')),
      ),
    );
  }
}

class _PracticeBody extends ConsumerStatefulWidget {
  const _PracticeBody({required this.days});

  final List<TradingDay> days;

  @override
  ConsumerState<_PracticeBody> createState() => _PracticeBodyState();
}

class _PracticeBodyState extends ConsumerState<_PracticeBody> {
  late final PracticeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(practiceControllerProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.start(widget.days);
    });
  }

  @override
  void dispose() {
    // Stop the replay ticks and save the day when leaving the screen.
    _controller.leave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(practiceControllerProvider);
    final ctx = s.context;
    if (ctx == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final now = ctx.today[s.cursor].time;
    final timeText =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              kPracticeDisclaimer,
              style: TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.finished
                ? 'Session date: ${s.date}'
                : 'Date hidden until 15:30 · Candle $timeText',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          SizedBox(height: 300, child: CandleChart(snapshot: s)),
          const SizedBox(height: 8),
          ReplayControls(snapshot: s),
          OrderPanel(snapshot: s),
          const SizedBox(height: 12),
          TradePanel(snapshot: s),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
