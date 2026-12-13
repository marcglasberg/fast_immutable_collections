// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

void main() {
  void checkSearch<T>(int Function(bool Function(T), [int?]) search, List<T> expected,
      {bool rejectsNegativeStart = false}) {
    final n = expected.length;
    for (final start in [-100, -1, n, n + 1, 100]) {
      var calls = 0;
      if (start < 0 && rejectsNegativeStart) {
        expect(() => search((_) => fail("Called predicate"), start), throwsArgumentError);
      } else {
        expect(search((_) => ++calls == 1, start), start < 0 ? -1 : n - 1);
        expect(calls, start < 0 || n == 0 ? 0 : 1);
      }
    }

    expect(search((_) => true), n - 1);
    expect(search((_) => true, null), n - 1);
    expect(search((_) => false), -1);
    for (var start = 0; start < n; start++) {
      final seen = <T>[];
      expect(
          search((value) {
            seen.add(value);
            return false;
          }, start),
          -1);
      expect(seen, expected.take(start + 1).toList().reversed);
      expect(search((_) => true, start), start);
      expect(search((value) => value == expected.first, start), 0);
    }
  }

  for (final items in <List<int?>>[
    [],
    [null],
    [4, null, 1, 3]
  ]) {
    test("IList.lastIndexWhere for $items", () {
      final source = items.lock;
      checkSearch<int?>(source.lastIndexWhere, items, rejectsNegativeStart: true);
      checkSearch<int?>(source.add(7).lastIndexWhere, [...items, 7], rejectsNegativeStart: true);
    });

    final views = <String, List<int?>>{
      "ListSet": ListSet.of(items),
      "ListSetView": ListSetView(items.toSet()),
      "ReversedListView": items.reversed.toList().reversedView,
      "UnmodifiableListFromIList": items.lock.unlockView,
      "UnmodifiableListFromIList.fromList": UnmodifiableListFromIList.fromList(items),
      "ModifiableListFromIList": items.lock.unlockLazy,
    };
    for (final entry in views.entries) {
      test("${entry.key}.lastIndexWhere for $items including cast and recast", () {
        final view = entry.value;
        checkSearch<int?>(view.lastIndexWhere, items);
        final cast = view.cast<num?>();
        checkSearch<num?>(cast.lastIndexWhere, items);
        checkSearch<int?>(cast.cast<int?>().lastIndexWhere, items);
      });
    }
  }

  test("checks use the current length without causing a copy", () {
    final source = [1, 2, 3].lock;
    final view = ModifiableListFromIList(source);
    final cast = view.cast<num>();
    expect(cast.lastIndexWhere((_) => true, 3), 2);
    expect(view.lock, same(source));
    view.add(4);
    expect(cast.lastIndexWhere((_) => true, 3), 3);
    view.clear();
    expect(cast.lastIndexWhere((_) => true, 0), -1);
    expect(cast.lastIndexWhere((_) => true), -1);
  });

  test("a negative start skips incompatible values", () {
    final items = <Object?>["x", 1];
    for (final view in <List<Object?>>[
      items.lock.unlockView,
      items.lock.unlockLazy,
      items.reversedView,
      ListSet.of(items),
      ListSetView(items.toSet()),
    ]) {
      final cast = view.cast<int>();
      expect(cast.lastIndexWhere((_) => true, -1), -1);
      expect(() => cast.lastIndexWhere((_) => false), throwsA(isA<TypeError>()));
      final valid = view.indexOf(1);
      expect(cast.lastIndexWhere((_) => true, valid), valid);
    }
  });
}
