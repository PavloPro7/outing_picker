import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/domain/wheel.dart';

void main() {
  test('every option has the same chance', () {
    for (final count in [2, 3]) {
      final random = Random(42);
      final hits = List.filled(count, 0);
      const spins = 30000;
      for (var i = 0; i < spins; i++) {
        hits[spinIndex(count, random)]++;
      }
      final expected = spins / count;
      for (final hit in hits) {
        // Within 3% of an even split.
        expect((hit - expected).abs() / expected, lessThan(0.03));
      }
    }
  });

  test('the wheel rests with the pointer inside the chosen slice', () {
    for (final count in [2, 3, 4]) {
      for (var index = 0; index < count; index++) {
        final turns = restingTurns(index: index, count: count);
        // The wheel turned clockwise by `turns`, so the point under the
        // pointer at the top sits at this clockwise position on the wheel:
        final underPointer = (1 - turns % 1) % 1;
        expect((underPointer * count).floor(), index);
      }
    }
  });
}
