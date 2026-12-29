/// Exponential moving average over [values].
///
/// Seeded with the first value. Returns a list the same length as [values],
/// where element i is the EMA after value i.
List<double> ema(List<double> values, int period) {
  assert(period > 0);
  if (values.isEmpty) return const [];
  final k = 2 / (period + 1);
  final out = List<double>.filled(values.length, 0);
  out[0] = values[0];
  for (var i = 1; i < values.length; i++) {
    out[i] = values[i] * k + out[i - 1] * (1 - k);
  }
  return out;
}
