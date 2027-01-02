import 'package:flutter/material.dart';
import 'package:nifty_practice/core/spacing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/practice_disclaimer.dart';
import '../../core/result.dart';
import '../../data/practice_record.dart';
import '../../data/practice_store.dart';
import 'practice_analyzer.dart';

/// Reviews the most recent saved practice day with Claude.
class AiAnalysisScreen extends ConsumerStatefulWidget {
  const AiAnalysisScreen({super.key});

  @override
  ConsumerState<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends ConsumerState<AiAnalysisScreen> {
  bool _busy = false;
  String? _analysis;
  String? _error;

  Future<void> _analyze(PracticeRecord record) async {
    final analyzer = ref.read(practiceAnalyzerProvider);
    if (analyzer == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _analysis = null;
    });
    final result = await analyzer.analyze(record);
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (result) {
        case Success(:final value):
          _analysis = value;
        case Failure(:final message):
          _error = 'Analysis failed. ${_friendly(message)}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final analyzer = ref.watch(practiceAnalyzerProvider);
    final records = ref.watch(practiceStoreProvider).all();
    final latest = records.isEmpty ? null : records.first;

    return Scaffold(
      appBar: AppBar(title: const Text('AI analysis')),
      body: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          const PracticeDisclaimer(),
          const SizedBox(height: Space.lg),
          if (analyzer == null)
            const Text(
              'AI analysis is not set up in this build yet. '
              'It needs a Firebase project and the analysis function deployed.',
            )
          else if (latest == null || latest.trades.isEmpty)
            const Text(
              'Practise a day with at least one trade, then come back.',
            )
          else ...[
            Text(
              'Latest practice day: ${latest.completed ? latest.date : 'incomplete session'}'
              ' · ${latest.trades.length} trade(s)',
            ),
            const SizedBox(height: Space.md),
            FilledButton(
              onPressed: _busy ? null : () => _analyze(latest),
              child: Padding(
                padding: const EdgeInsets.all(Space.md),
                child: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Analyse my latest day'),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: Space.lg),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          if (_analysis != null) ...[
            const SizedBox(height: Space.lg),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: SelectableText(_analysis!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _friendly(String text) {
  if (text.contains('resource-exhausted')) {
    return "You've reached today's limit. Try again tomorrow.";
  }
  if (text.contains('unauthenticated')) return 'Sign-in is needed first.';
  // Show the real error while the setup is being tested.
  return 'Details: $text';
}
