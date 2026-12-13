// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections
// ignore_for_file: prefer_const_constructors, prefer_final_locals, prefer_final_in_for_each
import "dart:collection";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

import "set_view_checks.dart";

void main() {
  checkSetReads(UnmodifiableSetFromISet<int?>.fromSet);
  checkSetReads((source) => UnmodifiableSetFromISet(source.lock));

  test("rejects empty mutations and callbacks without reading input", () {
    for (final view in [
      UnmodifiableSetFromISet<int?>(null),
      UnmodifiableSetFromISet.fromSet({1, null}),
    ]) {
      final input = Iterable<int>.generate(1, (_) => fail("Read input"));
      expect(view.clear, throwsUnsupportedError);
      expect(() => view.removeAll([null]), throwsUnsupportedError);
      expect(() => view.addAll(input), throwsUnsupportedError);
      expect(() => view.removeAll(input), throwsUnsupportedError);
      expect(() => view.retainAll(input), throwsUnsupportedError);
      expect(() => view.removeWhere((_) => fail("Called predicate")), throwsUnsupportedError);
      expect(() => view.retainWhere((_) => fail("Called predicate")), throwsUnsupportedError);
    }
  });

  test("lookup and copies respect source equality", () {
    final a = [1];
    final source = LinkedHashSet<List<int>>(
      equals: (x, y) => x.first == y.first,
      hashCode: (x) => x.first,
    )..add(a);
    final view = UnmodifiableSetFromISet.fromSet(source);
    expect(view.lookup([1]), same(a));
    final copy = view.toSet();
    expect(copy.add([1]), isFalse);
    copy.clear();
    expect(source.single, same(a));
  });

  test("casts and lazy transformations follow edits but lock is independent", () {
    final source = <Object?>{1, "x"};
    final view = UnmodifiableSetFromISet.fromSet(source);
    final snapshot = view.lock;
    final cast = view.cast<int>();
    final lazy = cast.map((x) => x + 1);
    expect(() => cast.last, throwsA(isA<TypeError>()));
    final Set<Object?> wide = cast;
    expect(() => wide.remove("x"), throwsUnsupportedError);
    final it = view.iterator..moveNext();
    source
      ..remove("x")
      ..add(2);
    expect(it.moveNext, throwsConcurrentModificationError);
    expect(lazy, [2, 3]);
    expect(snapshot, [1, "x"]);
    expect(UnmodifiableSetFromISet(snapshot).lock, same(snapshot));
  });
  //
  test("Empty Initialization", () {
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(null);
    expect(unmodifiableSetView.lock, allOf(isA<ISet<int>>(), <int>{}));
  });

  test("length", () {
    const Set<int> baseSet = {1, 2, 3};
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(baseSet.lock),
        unmodifiableSetViewFromSet = UnmodifiableSetFromISet.fromSet(baseSet);
    final List<UnmodifiableSetFromISet<int>> views = [
      unmodifiableSetView,
      unmodifiableSetViewFromSet
    ];

    views.forEach((UnmodifiableSetFromISet<int> view) => expect(view.length, 3));
  });

  test("lock", () {
    const Set<int> baseSet = {1, 2, 3};
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(baseSet.lock),
        unmodifiableSetViewFromSet = UnmodifiableSetFromISet.fromSet(baseSet);
    final List<UnmodifiableSetFromISet<int>> views = [
      unmodifiableSetView,
      unmodifiableSetViewFromSet
    ];

    views.forEach(
        (UnmodifiableSetFromISet<int> view) => expect(view.lock, allOf(isA<ISet<int>>(), baseSet)));
  });

  test("isEmpty | isNotEmpty", () {
    const Set<int> baseSet = {1, 2, 3};
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(baseSet.lock),
        unmodifiableSetViewFromSet = UnmodifiableSetFromISet.fromSet(baseSet);
    final List<UnmodifiableSetFromISet<int>> views = [
      unmodifiableSetView,
      unmodifiableSetViewFromSet
    ];

    views.forEach((UnmodifiableSetFromISet<int> view) {
      expect(view.isEmpty, isFalse);
      expect(view.isNotEmpty, isTrue);
    });
  });

  test("toSet", () {
    const Set<int> baseSet = {1, 2, 3};
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(baseSet.lock),
        unmodifiableSetViewFromSet = UnmodifiableSetFromISet.fromSet(baseSet);
    final List<UnmodifiableSetFromISet<int>> views = [
      unmodifiableSetView,
      unmodifiableSetViewFromSet
    ];

    views.forEach((UnmodifiableSetFromISet<int> view) => expect(view.toSet(), baseSet));
  });

  test("contains", () {
    const Set<int> baseSet = {1, 2, 3};
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(baseSet.lock),
        unmodifiableSetViewFromSet = UnmodifiableSetFromISet.fromSet(baseSet);
    final List<UnmodifiableSetFromISet<int>> views = [
      unmodifiableSetView,
      unmodifiableSetViewFromSet
    ];

    views.forEach((UnmodifiableSetFromISet<int> view) {
      expect(view.contains(1), isTrue);
      expect(view.contains(2), isTrue);
      expect(view.contains(3), isTrue);
      expect(view.contains(4), isFalse);
      final Set<int?> wide = view;
      expect(wide.contains(null), isFalse);
    });
  });

  test("lookup", () {
    const Set<int> baseSet = {1, 2, 3};
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(baseSet.lock),
        unmodifiableSetViewFromSet = UnmodifiableSetFromISet.fromSet(baseSet);
    final List<UnmodifiableSetFromISet<int>> views = [
      unmodifiableSetView,
      unmodifiableSetViewFromSet
    ];

    views.forEach((UnmodifiableSetFromISet<int> view) {
      expect(view.lookup(1), 1);
      expect(view.lookup(2), 2);
      expect(view.lookup(3), 3);
      expect(view.lookup(4), null);
    });
  });

  test("iterator", () {
    const Set<int> baseSet = {1, 2, 3};
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(baseSet.lock),
        unmodifiableSetViewFromSet = UnmodifiableSetFromISet.fromSet(baseSet);
    final Iterator<int?> iterator = unmodifiableSetView.iterator,
        iteratorFromSet = unmodifiableSetViewFromSet.iterator;
    final List<Iterator<int?>> iterators = [iterator, iteratorFromSet];

    iterators.forEach((Iterator<int?> iterator) {
      int count = 0;
      final Set<int?> result = {};
      while (iterator.moveNext()) {
        count++;
        result.add(iterator.current);
      }
      expect(count, baseSet.length);
      expect(result, baseSet);
    });
  });

  test("add", () {
    const Set<int> baseSet = {1, 2, 3};
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(baseSet.lock),
        unmodifiableSetViewFromSet = UnmodifiableSetFromISet.fromSet(baseSet);
    final List<UnmodifiableSetFromISet<int>> views = [
      unmodifiableSetView,
      unmodifiableSetViewFromSet
    ];

    views.forEach(
        (UnmodifiableSetFromISet<int> view) => expect(() => view.add(4), throwsUnsupportedError));
  });

  test("remove", () {
    const Set<int> baseSet = {1, 2, 3};
    final UnmodifiableSetFromISet<int> unmodifiableSetView = UnmodifiableSetFromISet(baseSet.lock),
        unmodifiableSetViewFromSet = UnmodifiableSetFromISet.fromSet(baseSet);
    final List<UnmodifiableSetFromISet<int>> views = [
      unmodifiableSetView,
      unmodifiableSetViewFromSet
    ];

    views.forEach((UnmodifiableSetFromISet<int> view) =>
        expect(() => view.remove(2), throwsUnsupportedError));
  });
}
