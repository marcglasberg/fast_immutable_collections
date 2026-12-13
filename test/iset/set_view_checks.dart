import "package:test/test.dart";

void checkSetReads(Set<int?> Function(Set<int?>) create) {
  for (final source in <Set<int?>>[
    {},
    {null},
    {3, null, 1, 2}
  ]) {
    test("Set reads and independent results for $source", () {
      final items = source.toList();
      final view = create(source);
      expect(view, source);
      expect(view.cast<int?>(), same(view));
      expect(view.cast<Object?>().toList(), items);
      expect(view.length, source.length);
      expect(view.isEmpty, source.isEmpty);
      expect(view.isNotEmpty, source.isNotEmpty);
      expect(view.join(","), source.join(","));
      expect(view.toString(), source.toString());
      expect(view.contains(null), source.contains(null));
      expect(view.lookup(null), isNull);
      expect(view.lookup(1), source.lookup(1));
      expect(view.containsAll(items), isTrue);
      expect(view.containsAll([9]), isFalse);
      expect(view.whereType<int>(), items.whereType<int>());
      expect(view.followedBy([1]), [...items, 1]);
      expect(view.expand((e) => [e, e]), items.expand((e) => [e, e]));
      expect(view.map((e) => e ?? 0), items.map((e) => e ?? 0));
      expect(view.where((e) => e != null), items.whereType<int>());
      expect(view.skip(1), items.skip(1));
      expect(view.take(2), items.take(2));
      expect(view.skipWhile((e) => e != null), items.skipWhile((e) => e != null));
      expect(view.takeWhile((e) => e != null), items.takeWhile((e) => e != null));
      expect(view.any((e) => e == 1), source.contains(1));
      expect(view.every((e) => e != 9), isTrue);
      expect(view.fold<int>(0, (a, e) => a + (e ?? 0)), items.length > 1 ? 6 : 0);
      expect(view.firstWhere((e) => e == 9, orElse: () => 7), 7);
      expect(view.lastWhere((e) => e == 9, orElse: () => 7), 7);
      expect(view.singleWhere((e) => e == 9, orElse: () => 7), 7);
      expect(() => view.firstWhere((_) => false), throwsStateError);
      expect(() => view.lastWhere((_) => false), throwsStateError);
      expect(() => view.singleWhere((_) => false), throwsStateError);
      if (source.isEmpty) {
        expect(() => view.first, throwsStateError);
        expect(() => view.last, throwsStateError);
        expect(() => view.reduce((a, b) => b), throwsStateError);
      } else {
        expect(view.first, items.first);
        expect(view.last, items.last);
        expect(view.reduce((a, b) => b), items.last);
        expect(view.singleWhere((e) => e == null), isNull);
      }
      if (source.length == 1) {
        expect(view.single, isNull);
      } else {
        expect(() => view.single, throwsStateError);
        expect(() => view.singleWhere((_) => true), throwsStateError);
      }
      final seen = <int?>[];
      view.forEach(seen.add);
      expect(seen, items);
      for (var i = 0; i < items.length; i++) {
        expect(view.elementAt(i), items[i]);
      }
      expect(() => view.elementAt(-1), throwsRangeError);
      expect(() => view.elementAt(items.length), throwsRangeError);
      expect(() => view.take(-1), throwsRangeError);
      expect(() => view.skip(-1), throwsRangeError);
      expect(() => view.toList(growable: false).add(9), throwsUnsupportedError);
      expect(view.toList()..add(9), [...items, 9]);
      for (final other in <Set<int?>>[
        {},
        {3, null, 9},
        {...source}
      ]) {
        expect(view.union(other)..add(8), source.union(other)..add(8));
        expect(view.intersection(other)..add(8), source.intersection(other)..add(8));
        expect(view.difference(other)..add(8), source.difference(other)..add(8));
      }
      expect(view.toSet()..add(8), {...items, 8});
      expect(source.toList(), items);
      expect(view.toList(), items);
    });
  }
}
