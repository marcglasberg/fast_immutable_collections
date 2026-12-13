import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

void checkListReads(List<int?> Function(IList<int?>) create) {
  for (final items in <List<int?>>[
    [],
    [null],
    [2, null, 1, 2]
  ]) {
    test("List reads and copies for $items", () {
      final view = create(items.lock);
      expect(view.length, items.length);
      expect(view.isEmpty, items.isEmpty);
      expect(view.isNotEmpty, items.isNotEmpty);
      expect(view.cast<int?>(), same(view));
      expect(view.cast<Object?>(), items);
      expect(view.join("|"), items.join("|"));
      expect(view.toString(), items.toString());
      expect(view.asMap(), items.asMap());
      expect(view.reversed, items.reversed);
      expect(view.followedBy([9]), [...items, 9]);
      expect(view.whereType<int>(), items.whereType<int>());
      expect(view.expand((x) => [x, x]), items.expand((x) => [x, x]));
      expect(view.where((e) => e == null), items.where((e) => e == null));
      expect(view.takeWhile((e) => e != null), items.takeWhile((e) => e != null));
      expect(view.skipWhile((e) => e != null), items.skipWhile((e) => e != null));
      expect(view.any((e) => e == null), items.contains(null));
      expect(view.every((e) => e != null), !items.contains(null));
      final List<Object?> wide = view;
      expect(wide.contains("wrong type"), isFalse);
      expect(view.contains(null), items.contains(null));
      expect(view.fold<int>(0, (sum, e) => sum + (e ?? 0)), items.length > 1 ? 5 : 0);
      final visited = <int?>[];
      view.forEach(visited.add);
      expect(visited, items);
      expect(view.firstWhere((e) => e == 1, orElse: () => -1), items.length > 1 ? 1 : -1);
      expect(view.lastWhere((e) => e == 1, orElse: () => -1), items.length > 1 ? 1 : -1);
      expect(view.singleWhere((e) => e == null, orElse: () => -1), items.isEmpty ? -1 : null);
      expect(() => view.firstWhere((_) => false), throwsStateError);
      expect(() => view.singleWhere((_) => false), throwsStateError);
      expect(() => view.lastWhere((_) => false), throwsStateError);
      if (items.isEmpty) {
        expect(() => view.first, throwsStateError);
        expect(() => view.last, throwsStateError);
        expect(() => view.reduce((a, b) => a), throwsStateError);
      } else {
        expect(view.first, items.first);
        expect(view.last, items.last);
        expect(view.reduce((a, b) => b), items.last);
      }
      if (items.length == 1) {
        expect(view.single, items.single);
      } else {
        expect(() => view.single, throwsStateError);
        expect(() => view.singleWhere((_) => true), throwsStateError);
      }
      for (var i = -1; i <= items.length; i++) {
        if (i >= 0 && i < items.length) {
          expect(view[i], items[i]);
          expect(view.elementAt(i), items[i]);
        } else {
          expect(() => view[i], throwsRangeError);
        }
        if (i >= 0) {
          expect(view.skip(i), items.skip(i));
          expect(view.take(i), items.take(i));
          for (var j = i; j <= items.length; j++) {
            expect(view.getRange(i, j), items.getRange(i, j));
            expect(view.sublist(i, j)..add(3), [...items.sublist(i, j), 3]);
          }
        }
        for (final value in [null, 2, 4]) {
          bool matches(int? e) => e == value;
          expect(view.indexOf(value, i), items.indexOf(value, i));
          expect(view.indexWhere(matches, i), items.indexWhere(matches, i));
          expect(view.lastIndexOf(value, i), items.lastIndexOf(value, i));
          // JSArray can read past the end for start == length.
          // ListBase starts at the last element on both platforms.
          final start = i == items.length ? null : i;
          expect(view.lastIndexWhere(matches, i), items.lastIndexWhere(matches, start));
        }
      }
      expect(() => view.getRange(-1, 0), throwsRangeError);
      expect(() => view.getRange(0, view.length + 1), throwsRangeError);
      expect(() => view.sublist(1, 0), throwsRangeError);
      expect(() => view.skip(-1), throwsRangeError);
      expect(() => view.take(-1), throwsRangeError);
      expect(() => view.toList(growable: false).add(3), throwsUnsupportedError);
      expect(view.toList()..add(3), [...items, 3]);
      expect(view.toSet()..add(3), {...items, 3});
      expect((view + [3])..add(4), [...items, 3, 4]);
      expect(view, items);
    });
  }

  test("forward scans of pending additions do not require flattening", () {
    var source = IList<int?>();
    final previous = IList.flushFactor;
    addTearDown(() => IList.flushFactor = previous);
    IList.flushFactor = 30;
    for (var i = 0; i < 20; i++) {
      source = source.add(i);
    }
    final view = create(source);
    final seen = <int?>[];
    expect(view.any((e) => e == 19), isTrue);
    expect(view.every((e) => e != null), isTrue);
    expect(view.reduce((a, b) => a! + b!), 190);
    expect(view.firstWhere((x) => x == 18), 18);
    expect(view.singleWhere((x) => x == 17), 17);
    expect(view.indexWhere((_) => true, 20), -1);
    view.forEach(seen.add);
    expect(seen, List.generate(20, (i) => i));
    expect(view.fold<int>(0, (sum, e) => sum + e!), 190);
    expect(view.map((x) => x! + 1).toList(), List.generate(20, (i) => i + 1));
    expect(view.indexOf(19), 19);
    expect(view.indexOf(-1), -1);
    expect(view.map((x) => x).length, 20);
    expect(view.contains(18), isTrue);
    expect(view.getRange(17, 20), [17, 18, 19]);
    expect(source.isFlushed, isFalse);
  });
}
