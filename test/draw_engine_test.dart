// ©️2026 AHM
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:ahm_raffle/services/draw_engine.dart';

class FixedRandom implements Random {
  FixedRandom(this.values);
  final List<int> values;
  int cursor = 0;
  @override
  int nextInt(int max) => values[cursor++] % max;
  @override
  bool nextBool() => nextInt(2) == 1;
  @override
  double nextDouble() => nextInt(1000000) / 1000000;
}

void main() {
  group('DrawEngine', () {
    test('selects requested number of distinct entries', () {
      final result = DrawEngine.pick([10, 20, 30, 40], 3, random: FixedRandom([0, 0, 0]));
      expect(result.items.length, 3);
      expect(result.indices.toSet().length, 3);
    });

    test('keeps duplicate names as separate participant entries', () {
      final result = DrawEngine.pick(['Ali', 'Ali', 'Sara'], 2, random: FixedRandom([0, 0]));
      expect(result.items, ['Ali', 'Ali']);
      expect(result.indices.toSet().length, 2);
    });

    test('supports zero winners', () {
      expect(DrawEngine.pick([1, 2], 0).items, isEmpty);
    });

    test('rejects invalid winner count', () {
      expect(() => DrawEngine.pick([1, 2], 3), throwsRangeError);
      expect(() => DrawEngine.pick([1, 2], -1), throwsRangeError);
    });
  });
}
