// ©️2026 AHM
import 'dart:math';

/// Result of a draw. Indices identify entries, not names, so equal names
/// remain distinct participants.
class DrawResult<T> {
  const DrawResult({required this.items, required this.indices});
  final List<T> items;
  final List<int> indices;
}

class DrawEngine {
  DrawEngine._();

  /// Uniformly selects [count] distinct list entries without replacement.
  /// Uses a partial Fisher-Yates shuffle: O(n) copy, O(count) swaps.
  static DrawResult<T> pick<T>(
    List<T> candidates,
    int count, {
    Random? random,
  }) {
    if (count < 0 || count > candidates.length) {
      throw RangeError.range(count, 0, candidates.length, 'count');
    }
    if (count == 0) {
      return const DrawResult(items: [], indices: []);
    }
    final rng = random ?? Random.secure();
    final pool = List<T>.of(candidates);
    final indices = List<int>.generate(candidates.length, (i) => i);
    final selectedItems = <T>[];
    final selectedIndices = <int>[];

    for (var i = 0; i < count; i++) {
      final j = i + rng.nextInt(pool.length - i);
      final item = pool[i];
      pool[i] = pool[j];
      pool[j] = item;
      final index = indices[i];
      indices[i] = indices[j];
      indices[j] = index;
      selectedItems.add(pool[i]);
      selectedIndices.add(indices[i]);
    }
    return DrawResult(items: selectedItems, indices: selectedIndices);
  }
}
