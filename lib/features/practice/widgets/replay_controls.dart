import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../practice_controller.dart';

class ReplayControls extends ConsumerWidget {
  const ReplayControls({super.key, required this.snapshot});

  final PracticeSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(practiceControllerProvider.notifier);
    final done = snapshot.finished;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: done
              ? null
              : () => snapshot.playing ? c.pause() : c.play(),
          icon: Icon(snapshot.playing ? Icons.pause : Icons.play_arrow),
          label: Text(snapshot.playing ? 'Pause' : 'Play'),
        ),
        OutlinedButton.icon(
          onPressed: done
              ? null
              : () {
                  c.pause();
                  c.step();
                },
          icon: const Icon(Icons.skip_next),
          label: const Text('Step'),
        ),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 1, label: Text('1x')),
            ButtonSegment(value: 2, label: Text('2x')),
            ButtonSegment(value: 5, label: Text('5x')),
          ],
          selected: {snapshot.speed},
          onSelectionChanged: (s) => c.setSpeed(s.first),
        ),
      ],
    );
  }
}
