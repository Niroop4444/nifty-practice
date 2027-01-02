import 'package:flutter/material.dart';
import 'package:nifty_practice/core/strings.dart';
import 'package:nifty_practice/core/spacing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/candle_repository.dart';
import '../../data/practice_store.dart';
import '../../widgets/market_segmented_button.dart';
import '../../widgets/practice_disclaimer.dart';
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
        title: const Text(Strings.reset),
        content: const Text(Strings.resetPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(Strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, _ResetChoice.restartToday),
            child: const Text(Strings.restartSession),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, _ResetChoice.restartStats),
            child: const Text(Strings.restartStats),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, _ResetChoice.deleteAll),
            child: const Text(Strings.deleteAll),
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
            title: const Text(Strings.deleteAllTitle),
            content: const Text(
              Strings.deleteAllBody,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text(Strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(Strings.delete),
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
        const SnackBar(content: Text(Strings.resetDone)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(Strings.appTitle),
        actions: [
          IconButton(
            tooltip: Strings.reset,
            icon: const Icon(Icons.restart_alt),
            onPressed: () => _reset(context, ref),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MarketSegmentedButton(
              selected: ref.watch(marketProvider),
              onChanged: (m) {
                if (m == null) return;
                ref.read(marketProvider.notifier).select(m);
                ref.read(practiceControllerProvider.notifier).resetSession();
              },
            ),
            const SizedBox(height: Space.md),
            PracticeDisclaimer(text: ref.watch(marketProvider).disclaimer),
            const SizedBox(height: Space.xxl),
            FilledButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const PracticeScreen())),
              child: const Padding(
                padding: EdgeInsets.all(Space.md),
                child: Text(Strings.startTrading),
              ),
            ),
            const SizedBox(height: Space.md),
            OutlinedButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const HistoryScreen())),
              child: const Padding(
                padding: EdgeInsets.all(Space.md),
                child: Text(Strings.previousPerformances),
              ),
            ),
            const SizedBox(height: Space.md),
            // Disabled for now: the analysis feature is on hold.
            OutlinedButton(
              onPressed: null,
              child: const Padding(
                padding: EdgeInsets.all(Space.md),
                child: Text(Strings.aiAnalysis),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ResetChoice { restartToday, restartStats, deleteAll }
