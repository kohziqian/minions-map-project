// Groups items by a label; groups come back sorted by label.
Map<String, List<T>> groupSorted<T>(
  Iterable<T> items,
  String Function(T) keyOf,
) {
  final map = <String, List<T>>{};
  for (final item in items) {
    map.putIfAbsent(keyOf(item), () => <T>[]).add(item);
  }
  final keys = map.keys.toList()..sort();
  return {for (final k in keys) k: map[k]!};
}
