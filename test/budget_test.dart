import 'package:flutter_test/flutter_test.dart';
import 'package:outing_picker/domain/outing.dart';

import 'fakes.dart';

void main() {
  test('a pick fits only when its upper estimate is under the cap', () {
    final request = sampleRequest(budgetEur: 100);
    expect(BudgetCheck.of(samplePick('a', maxEur: 100), request).fits, isTrue);
    expect(BudgetCheck.of(samplePick('b', maxEur: 101), request).fits, isFalse);
    // A low end under the cap is not enough.
    expect(
      BudgetCheck.of(samplePick('c', minEur: 20, maxEur: 140), request).fits,
      isFalse,
    );
  });

  test('share of the cap stays between 0 and 1', () {
    final request = sampleRequest(budgetEur: 200);
    expect(BudgetCheck.of(samplePick('a', maxEur: 50), request).share, 0.25);
    expect(BudgetCheck.of(samplePick('b', maxEur: 900), request).share, 1);
  });

  test('a pick adds up the price ranges of its stops', () {
    final pick = Pick(
      id: 'p',
      title: 't',
      reason: 'r',
      stops: [
        ...samplePick('a', minEur: 40, maxEur: 80).stops,
        ...samplePick('b', minEur: 32, maxEur: 48).stops,
        ...samplePick('c', minEur: 0, maxEur: 0).stops,
      ],
    );
    expect(pick.minEur, 72);
    expect(pick.maxEur, 128);
  });
}
