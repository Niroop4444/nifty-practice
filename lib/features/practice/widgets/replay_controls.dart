import 'package:flutter/material.dart';
import 'package:nifty_practice/core/strings.dart';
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
          label: Text(snapshot.playing ? Strings.pause : Strings.play),
        ),
        OutlinedButton.icon(
          onPressed: done
              ? null
              : () {
                  c.pause();
                  c.step();
                },
          icon: const Icon(Icons.skip_next),
          label: const Text(Strings.step),
        ),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 1, label: Text(Strings.speed1x)),
            ButtonSegment(value: 2, label: Text(Strings.speed2x)),
            ButtonSegment(value: 5, label: Text(Strings.speed5x)),
          ],
          selected: {snapshot.speed},
          onSelectionChanged: (s) => c.setSpeed(s.first),
        ),
      ],
    );
  }
}
