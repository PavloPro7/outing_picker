/// The wheel's choice, kept apart from its animation so it can be tested.
library;

import 'dart:math';

/// Picks one of [count] options with equal chance.
int spinIndex(int count, Random random) {
  assert(count > 0, 'The wheel needs at least one option');
  return random.nextInt(count);
}

/// The rotation, in turns, after which the pointer at the top rests on the
/// middle of slice [index] of [count], following [fullTurns] whole turns.
double restingTurns({
  required int index,
  required int count,
  int fullTurns = 4,
}) {
  final slice = 1 / count;
  // Slice 0 starts at the top and slices run clockwise. Turning the wheel
  // clockwise by (1 - middle of the slice) brings that middle to the top.
  return fullTurns + (1 - (index + 0.5) * slice);
}
