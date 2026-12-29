import 'dart:math';

/// Picks a random practice day index from [dayCount] bundled days.
///
/// Day 0 is never picked, so every practice day has a previous session
/// for the previous-day high, low and close lines.
int pickPracticeDayIndex(int dayCount, {Random? random}) {
  if (dayCount < 2) {
    throw ArgumentError('Need at least 2 days so a previous day exists.');
  }
  return 1 + (random ?? Random()).nextInt(dayCount - 1);
}
