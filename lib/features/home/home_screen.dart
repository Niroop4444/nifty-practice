import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/candle_repository.dart';
import '../../data/practice_store.dart';
import '../history/history_screen.dart';
import '../practice/practice_controller.dart';
import '../practice/practice_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Offers the three reset choices and applies the one the user picks.
  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final choice = await showDialog<_ResetChoice>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset'),
        content: const Text('What should be reset?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, _ResetChoice.restartToday),
            child: const Text('Restart current session'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, _ResetChoice.restartStats),
            child: const Text('Restart stats from zero'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, _ResetChoice.deleteAll),
            child: const Text('Delete all history'),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;

    final store = ref.read(practiceStoreProvider);
    switch (choice) {
      case _ResetChoice.restartToday:
        ref.read(practiceControllerProvider.notifier).resetSession();
      case _ResetChoice.restartStats:
        await store.restartStats();
      case _ResetChoice.deleteAll:
        final sure = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete all saved days?'),
            content: const Text(
              'Every saved practice day and its stats will be deleted. This cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (sure == true) {
          await store.deleteAll();
          ref.read(practiceControllerProvider.notifier).resetSession();
        }
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reset done.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice Trading'),
        actions: [
          IconButton(
            tooltip: 'Reset',
            icon: const Icon(Icons.restart_alt),
            onPressed: () => _reset(context, ref),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<Market>(
              segments: [
                for (final m in Market.values)
                  ButtonSegment(value: m, label: Text(m.label)),
              ],
              selected: {ref.watch(marketProvider)},
              onSelectionChanged: (sel) {
                ref.read(marketProvider.notifier).select(sel.first);
                ref.read(practiceControllerProvider.notifier).resetSession();
              },
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(ref.watch(marketProvider).disclaimer),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const PracticeScreen())),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Start trading'),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const HistoryScreen())),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Previous performances'),
              ),
            ),
            const SizedBox(height: 12),
            // Disabled for now: the analysis feature is on hold.
            OutlinedButton(
              onPressed: null,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('AI analysis'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ResetChoice { restartToday, restartStats, deleteAll }
