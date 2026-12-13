// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections
// ignore_for_file: prefer_const_constructors, prefer_final_locals, prefer_final_in_for_each
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

import "set_view_checks.dart";

void main() {
  checkSetReads((source) => ModifiableSetFromISet(source.lock));
  checkSetReads((source) => ModifiableSetFromISet<int?>(null)..addAll(source));

  test("bulk changes on addition chains preserve order and ignore duplicates", () {
    final source = <int?>{1, null}.lock.add(2);
    final view = ModifiableSetFromISet(source);
    view
      ..addAll(view)
      ..addAll([null, 2])
      ..removeAll([9, "x"]);
    expect(view.lock, same(source));
    view.addAll([1, 3, 4, 3]);
    expect(view.toList(), [1, null, 2, 3, 4]);
    final other = ModifiableSetFromISet(source);
    other.removeAll([9, null, 2]);
    expect(other.single, 1);
    expect(source.toList(), [1, null, 2]);
  });

  test("toSet honors the configured sorting of pending additions", () {
    for (final mutable in [false, true]) {
      final source = ISet.withConfig({3, 1}, const ConfigSet(sort: true)).add(2);
      final view = mutable ? source.unlockLazy : source.unlockView;
      expect(view.toSet().toList(), [1, 2, 3]);
    }
  });

  test("no changes preserve sharing and iterator validity", () {
    final source = <int?>{1, null}.lock;
    final view = ModifiableSetFromISet(source);
    final it = view.iterator;
    expect(view.add(1), isFalse);
    expect(view.remove(9), isFalse);
    view
      ..addAll([1, null])
      ..removeAll(["x", 2])
      ..retainAll([null, 1, 2])
      ..retainAll(view)
      ..removeWhere((_) => false)
      ..retainWhere((_) => true);
    expect(view.lock, same(source));
    expect(it.moveNext(), isTrue);
    expect(it.current, 1);
    final lazy = view.whereType<int>();
    view
      ..remove(null)
      ..add(2);
    expect(it.moveNext, throwsConcurrentModificationError);
    expect(lazy, [1, 2]);
    expect(source, [1, null]);
    final snapshot = view.lock;
    view
      ..retainAll([2, 3])
      ..add(3);
    expect(view, [2, 3]);
    expect(snapshot, [1, 2]);
    view.removeAll(view);
    expect(view, isEmpty);
  });

  test("filters visit once in order before and after detachment", () {
    for (var mask = 0; mask < 32; mask++) {
      for (final retain in [true, false]) {
        for (final detached in [true, false]) {
          final source = {0, 1, 2, 3, 4};
          final view = ModifiableSetFromISet(source.lock);
          if (detached)
            view
              ..add(5)
              ..remove(5);
          final seen = <int>[];
          bool selected(int i) => mask & (1 << i) != 0;
          bool testItem(int i) {
            seen.add(i);
            return selected(i);
          }

          if (retain) {
            view.retainWhere(testItem);
            source.retainWhere(selected);
          } else {
            view.removeWhere(testItem);
            source.removeWhere(selected);
          }
          expect(seen, [0, 1, 2, 3, 4]);
          expect(view.toList(), source.toList());
        }
      }
    }
  });

  test("casts write through and structural edits invalidate iteration", () {
    final view = ModifiableSetFromISet({1, 2}.lock);
    final cast = view.cast<num>();
    expect(() => cast.add(1.5), throwsA(isA<TypeError>()));
    expect(() => view.removeWhere((x) => cast.add(3)), throwsConcurrentModificationError);
    expect(cast.remove(1), isTrue);
    expect(view, [2, 3]);
    expect(() => view.forEach((_) => view.clear()), throwsConcurrentModificationError);
    final other = ModifiableSetFromISet({1, 2}.lock);
    final it = other.iterator..moveNext();
    other.retainAll([]);
    expect(it.moveNext, throwsConcurrentModificationError);
    expect(other, isEmpty);
    other.add(3);
    expect(other.single, 3);
  });
  //
  test("length", () {
    const Set<int> baseSet = {1, 2, 3};
    final ISet<int> iset = baseSet.lock;
    final ModifiableSetFromISet<int> modifiableSetView = ModifiableSetFromISet(iset);
    expect(modifiableSetView.length, baseSet.length);
  });

  test("lock", () {
    const Set<int> baseSet = {1, 2, 3};
    final ISet<int> iset = baseSet.lock;
    final ModifiableSetFromISet<int> modifiableSetView = ModifiableSetFromISet(iset);
    expect(modifiableSetView.lock, allOf(isA<ISet<int>>(), baseSet));
  });

  test("isEmpty | isNotEmpty", () {
    final ModifiableSetFromISet<int> modifiableSetView = ModifiableSetFromISet({1, 2, 3}.lock);
    expect(modifiableSetView.isEmpty, isFalse);
    expect(modifiableSetView.isNotEmpty, isTrue);
  });

  test("contains", () {
    final ModifiableSetFromISet<int> modifiableSetView = ModifiableSetFromISet({1, 2, 3}.lock);
    expect(modifiableSetView.contains(1), isTrue);
    expect(modifiableSetView.contains(2), isTrue);
    expect(modifiableSetView.contains(3), isTrue);
    expect(modifiableSetView.contains(4), isFalse);
    final Set<int?> wide = modifiableSetView;
    expect(wide.contains(null), isFalse);
  });

  test("iterator", () {
    const Set<int> baseSet = {1, 2, 3};
    final ISet<int> iset = baseSet.lock;
    final ModifiableSetFromISet<int> modifiableSetView = ModifiableSetFromISet(iset);
    final Iterator<int?> iterator = modifiableSetView.iterator;

    int count = 0;
    final Set<int?> result = {};
    while (iterator.moveNext()) {
      count++;
      result.add(iterator.current);
    }
    expect(count, baseSet.length);
    expect(result, baseSet);
  });

  test("toSet", () {
    const Set<int> baseSet = {1, 2, 3};
    final ISet<int> iset = baseSet.lock;
    final ModifiableSetFromISet<int> modifiableSetView = ModifiableSetFromISet(iset);
    expect(modifiableSetView.toSet(), baseSet);
  });

  test("lookup", () {
    final ModifiableSetFromISet<int> modifiableSetView = ModifiableSetFromISet({1, 2, 3}.lock);
    expect(modifiableSetView.lookup(1), 1);
    expect(modifiableSetView.lookup(2), 2);
    expect(modifiableSetView.lookup(3), 3);
    expect(modifiableSetView.lookup(4), null);
  });

  test("add", () {
    final ModifiableSetFromISet<int> modifiableSetView = ModifiableSetFromISet({1, 2, 3}.lock);
    expect(modifiableSetView.add(3), isFalse);
    expect(modifiableSetView.add(4), isTrue);
    expect(modifiableSetView.length, 4);
    expect(modifiableSetView.contains(4), isTrue);
    final Set<int?> wide = modifiableSetView;
    expect(wide.contains(null), isFalse);
  });

  test("remove", () {
    final ModifiableSetFromISet<int> modifiableSetView = ModifiableSetFromISet({1, 2, 3}.lock);
    expect(modifiableSetView.remove(4), isFalse);
    expect(modifiableSetView.remove(3), isTrue);
    expect(modifiableSetView.length, 2);
    expect(modifiableSetView.contains(3), isFalse);
    final Set<int?> wide = modifiableSetView;
    expect(wide.contains(null), isFalse);
  });
}
