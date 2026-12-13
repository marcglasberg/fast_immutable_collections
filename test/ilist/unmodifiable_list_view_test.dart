// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections
// ignore_for_file: prefer_const_constructors, prefer_final_locals, prefer_final_in_for_each
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

import "list_view_checks.dart";

void main() {
  checkListReads(UnmodifiableListFromIList<int?>.new);
  checkListReads((items) => UnmodifiableListFromIList.fromList(items.unlock));

  test("all mutations fail immediately, even on empty ranges and missing items", () {
    for (final source in <List<int>>[
      [],
      [1],
      [2, 1]
    ]) {
      for (final view in [
        UnmodifiableListFromIList.fromList(source),
        UnmodifiableListFromIList(source.lock),
      ]) {
        final input = Iterable<int>.generate(1, (_) => fail("Read input"));
        for (final change in <void Function()>[
          () => view.length = 0,
          () => view[0] = null,
          () => view.first = 1,
          () => view.last = 1,
          () => view.clear(),
          () => view.add(null),
          () => view.addAll(input),
          () => view.insert(0, 3),
          () => view.insertAll(0, input),
          () => view.remove(9),
          () => view.removeAt(0),
          () => view.removeLast(),
          () => view.removeWhere((_) => fail("Called predicate")),
          () => view.retainWhere((_) => fail("Called predicate")),
          () => view.removeRange(0, 0),
          () => view.fillRange(0, 0),
          () => view.setRange(0, 0, input),
          () => view.setAll(0, input),
          () => view.replaceRange(0, 0, input),
          () => view.sort((a, b) => fail("Called comparator")),
          () => view.shuffle(),
        ]) {
          expect(change, throwsUnsupportedError);
        }
      }
    }
  });

  test("live List source, lazy casts and lock snapshots", () {
    final source = <Object?>[1, "x"];
    final view = UnmodifiableListFromIList.fromList(source);
    final snapshot = view.lock;
    final cast = view.cast<int>();
    final List<Object?> wide = cast;
    expect(wide.contains("x"), isTrue);
    expect(cast.cast<Object?>(), same(view));
    final range = view.getRange(0, 2);
    final map = view.asMap();
    var calls = 0;
    final lazy = view.map((e) => ++calls);
    expect(() => cast.last, throwsA(isA<TypeError>()));
    expect(() => cast.add(4), throwsUnsupportedError);
    final it = view.iterator..moveNext();
    source
      ..[1] = 3
      ..add(4);
    expect(it.moveNext, throwsConcurrentModificationError);
    expect(cast, [1, 3, 4]);
    expect(range, [1, 3]);
    expect(map, source.asMap());
    expect(snapshot, [1, "x"]);
    expect(calls, 0);
    expect(lazy, [1, 2, 3]);
    expect(UnmodifiableListFromIList(snapshot).lock, same(snapshot));
  });

  test("copies have the declared type even when the input is narrower", () {
    final view = UnmodifiableListFromIList<num>([1].lock);
    expect(view.firstWhere((_) => false, orElse: () => 1.5), 1.5);
    expect(view.toList()..add(1.5), [1, 1.5]);
    expect(view.toSet()..add(1.5), {1, 1.5});
  });
  //
  test("Simple Empty Initialization", () {
    expect(UnmodifiableListFromIList([].lock).isEmpty, isTrue);
    expect(UnmodifiableListFromIList(null).isEmpty, isTrue);
  });

  test("[]", () {
    const List<int> baseList = [1, 2, 3];
    final UnmodifiableListFromIList<int> unmodifiableListView =
            UnmodifiableListFromIList(baseList.lock),
        unmodifiableListViewFromList = UnmodifiableListFromIList.fromList(baseList);
    final List<UnmodifiableListFromIList<int>> views = [
      unmodifiableListView,
      unmodifiableListViewFromList,
    ];

    views.forEach((UnmodifiableListFromIList<int> view) {
      expect(view[0], 1);
      expect(view[1], 2);
      expect(view[2], 3);
    });
  });

  test("length", () {
    const List<int> baseList = [1, 2, 3];
    final UnmodifiableListFromIList<int> unmodifiableListView =
            UnmodifiableListFromIList(baseList.lock),
        unmodifiableListViewFromList = UnmodifiableListFromIList.fromList(baseList);
    final List<UnmodifiableListFromIList<int>> views = [
      unmodifiableListView,
      unmodifiableListViewFromList,
    ];

    views.forEach((UnmodifiableListFromIList<int> view) => expect(view.length, baseList.length));
  });

  test("lock", () {
    const List<int> baseList = [1, 2, 3];
    final UnmodifiableListFromIList<int> unmodifiableListView =
            UnmodifiableListFromIList(baseList.lock),
        unmodifiableListViewFromList = UnmodifiableListFromIList.fromList(baseList);
    final List<UnmodifiableListFromIList<int>> views = [
      unmodifiableListView,
      unmodifiableListViewFromList,
    ];

    views.forEach((UnmodifiableListFromIList<int> view) =>
        expect(view.lock, allOf(isA<IList<int>>(), baseList)));
  });

  test("isEmpty | isNotEmpty", () {
    const List<int> baseList = [1, 2, 3];
    final UnmodifiableListFromIList<int> unmodifiableListView =
            UnmodifiableListFromIList(baseList.lock),
        unmodifiableListViewFromList = UnmodifiableListFromIList.fromList(baseList);
    final List<UnmodifiableListFromIList<int>> views = [
      unmodifiableListView,
      unmodifiableListViewFromList,
    ];

    views.forEach((UnmodifiableListFromIList<int> view) {
      expect(view.isEmpty, isFalse);
      expect(view.isNotEmpty, isTrue);
    });
  });

  test("[]=", () {
    const List<int> baseList = [1, 2, 3];
    final UnmodifiableListFromIList<int> unmodifiableListView =
            UnmodifiableListFromIList(baseList.lock),
        unmodifiableListViewFromList = UnmodifiableListFromIList.fromList(baseList);
    final List<UnmodifiableListFromIList<int>> views = [
      unmodifiableListView,
      unmodifiableListViewFromList,
    ];

    views.forEach((UnmodifiableListFromIList<int> view) =>
        expect(() => view[0] = 10, throwsUnsupportedError));
  });

  test("length", () {
    const List<int> baseList = [1, 2, 3];
    final UnmodifiableListFromIList<int> unmodifiableListView =
            UnmodifiableListFromIList(baseList.lock),
        unmodifiableListViewFromList = UnmodifiableListFromIList.fromList(baseList);
    final List<UnmodifiableListFromIList<int>> views = [
      unmodifiableListView,
      unmodifiableListViewFromList,
    ];

    views.forEach((UnmodifiableListFromIList<int> view) =>
        expect(() => view.length = 10, throwsUnsupportedError));
  });

  test("add", () {
    const List<int> baseList = [1, 2, 3];
    final UnmodifiableListFromIList<int> unmodifiableListView =
            UnmodifiableListFromIList(baseList.lock),
        unmodifiableListViewFromList = UnmodifiableListFromIList.fromList(baseList);
    final List<UnmodifiableListFromIList<int>> views = [
      unmodifiableListView,
      unmodifiableListViewFromList,
    ];

    views.forEach(
        (UnmodifiableListFromIList<int> view) => expect(() => view.add(4), throwsUnsupportedError));
  });

  test("addAll", () {
    const List<int> baseList = [1, 2, 3];
    final UnmodifiableListFromIList<int> unmodifiableListView =
            UnmodifiableListFromIList(baseList.lock),
        unmodifiableListViewFromList = UnmodifiableListFromIList.fromList(baseList);
    final List<UnmodifiableListFromIList<int>> views = [
      unmodifiableListView,
      unmodifiableListViewFromList,
    ];

    views.forEach((UnmodifiableListFromIList<int> view) =>
        expect(() => view.addAll([4, 5]), throwsUnsupportedError));
  });

  test("remove", () {
    const List<int> baseList = [1, 2, 3];
    final UnmodifiableListFromIList<int> unmodifiableListView =
            UnmodifiableListFromIList(baseList.lock),
        unmodifiableListViewFromList = UnmodifiableListFromIList.fromList(baseList);
    final List<UnmodifiableListFromIList<int>> views = [
      unmodifiableListView,
      unmodifiableListViewFromList,
    ];

    views.forEach((UnmodifiableListFromIList<int> view) =>
        expect(() => view.remove(3), throwsUnsupportedError));
  });
}
