// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections
// ignore_for_file: prefer_const_constructors, prefer_final_locals, prefer_final_in_for_each
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

import '../utils.dart';
import 'list_view_checks.dart';

void main() {
  checkListReads(ModifiableListFromIList<int?>.new);

  test("bulk edits read ListSetView sequentially, never by index", () {
    final values = _SequentialSetView({1, 2, 3});
    final view = ModifiableListFromIList([0, 0, 0, 0].lock);
    view.setRange(1, 4, values);
    expect(view, [0, 1, 2, 3]);
    view.insertAll(2, values);
    expect(view, [0, 1, 1, 2, 3, 2, 3]);
  });

  test("reads, empty changes and rejected indices do not detach", () {
    final source = [1, 2, 3].lock;
    final view = ModifiableListFromIList(source);
    view
      ..addAll([])
      ..addAll(Iterable<int>.empty())
      ..length = 3
      ..removeRange(1, 1)
      ..removeWhere((_) => false)
      ..retainWhere((_) => true)
      ..insertAll(1, [])
      ..setRange(1, 3, view, 1)
      ..setRange(0, 0, [])
      ..replaceRange(0, 3, view);
    expect(view.remove(9), isFalse);
    expect(() => view[4] = 1, throwsRangeError);
    expect(() => view.length = -1, throwsRangeError);
    expect(() => view.removeAt(3), throwsRangeError);
    expect(() => view.insert(4, 1), throwsRangeError);
    expect(() => view.setRange(1, 3, [9]), throwsStateError);
    expect(() => view.setRange(1, 2, view, -1), throwsRangeError);
    expect(() => view.setAll(-1, Iterable<int>.empty()), throwsRangeError);
    expect(() => view.replaceRange(2, 1, []), throwsRangeError);
    expect(view.lock, same(source));
    view.length = 0;
    expect(view, isEmpty);
    expect(source, [1, 2, 3]);
  });

  test("cast forwards Object arguments, checks writes, and sees lazy additions", () {
    final view = ModifiableListFromIList(<Object?>["hidden", 2].lock);
    final cast = view.cast<int>();
    final List<Object?> wide = cast;
    expect(wide.contains("hidden"), isTrue);
    cast.setRange(0, 1, [1]);
    view.addAll([3, 4].where((x) => x.isOdd));
    expect(cast, [1, 2, 3]);
    expect(view, [1, 2, 3]);
  });

  test("lazy views and iterators survive the first element write", () {
    for (final source in [
      [1, 2, 3].lock,
      [1, 2].lock.add(3)
    ]) {
      final view = ModifiableListFromIList(source);
      final cast = view.cast<num>();
      final range = view.getRange(1, 3);
      final lazy = view.map((x) => x * 2);
      final tail = view.skip(1);
      final head = view.take(2);
      final map = view.asMap();
      final reversed = view.reversed;
      final it = view.iterator..moveNext();
      cast[1] = 8;
      expect(it.moveNext(), isTrue);
      expect(it.current, 8);
      expect(it.moveNext(), isTrue);
      expect(it.moveNext(), isFalse);
      expect(() => cast.add(1.5), throwsTypeError);
      expect(cast.cast<int>(), same(view));
      final snapshot = view.lock;
      view
        ..first = 4
        ..last = 9
        ..add(5);
      expect(snapshot, [1, 8, 3]);
      expect(map, {0: 4, 1: 8, 2: 9, 3: 5});
      expect(reversed, [5, 9, 8, 4]);
      expect(range, [8, 9]);
      expect(lazy, [8, 16, 18, 10]);
      expect(head, [4, 8]);
      expect(tail, [8, 9, 5]);
      expect(source, [1, 2, 3]);
      expect(view.removeLast(), 5);
      view.clear();
      expect(range, isEmpty);
    }
  });

  test("combined edits match a growable list for all small ranges", () {
    for (var n = 0; n <= 5; n++) {
      final items = List<int?>.generate(n, (i) => i.isEven ? i : null);
      final source = items.lock;
      for (var start = 0; start <= n; start++) {
        for (var end = start; end <= n; end++) {
          for (final replacement in <List<int?>>[
            [],
            [8],
            [9, null, 6],
            items
          ]) {
            final expected = [...items]..replaceRange(start, end, replacement);
            final view = ModifiableListFromIList(source);
            view.replaceRange(start, end, identical(items, replacement) ? view : replacement);
            expect(view, expected);
            final lazy = ModifiableListFromIList(source);
            lazy.replaceRange(start, end, replacement.where((_) => true));
            expect(lazy, expected);
          }
          for (var skip = 0; skip <= n - (end - start); skip++) {
            final expected = [...items]..setRange(start, end, items, skip);
            final view = ModifiableListFromIList(source);
            view.setRange(start, end, view, skip);
            expect(view, expected);
            final cast = ModifiableListFromIList(source).cast<num?>();
            cast.setRange(start, end, cast, skip);
            expect(cast, expected);
          }
        }
      }
      expect(source, items);
    }
  });

  test("bulk writes consume lazy input once and stop at the requested end", () {
    final view = ModifiableListFromIList([1, 2, 3, 4].lock);
    Iterable<int> values() sync* {
      yield 0;
      yield 6;
      expect(view[1], 6);
      yield 7;
      throw StateError("end");
    }

    view.setRange(1, 3, values(), 1);
    expect(view, [1, 6, 7, 4]);
    expect(() => view.insertAll(1, values()), throwsStateError);
    expect(view, [1, 6, 7, 4]);
    expect(() => view.setRange(0, 3, [1].where((_) => true)), throwsStateError);
    view
      ..setAll(1, [3, 2])
      ..setAll(3, [5].where((_) => true))
      ..insert(1, 4);
    expect(view, [1, 4, 3, 2, 5]);
    view
      ..fillRange(0, 2, 8)
      ..shuffle()
      ..sort();
    expect(view, [2, 3, 5, 8, 8]);
    view
      ..removeWhere((x) => x.isEven)
      ..retainWhere((x) => x != 3);
    expect(view, [5]);
    view.addAll(view);
    expect(view, [5, 5]);
    expect(view.remove(5), isTrue);
    view.length = 0;
    expect(view, isEmpty);
  });

  test("structural mutations invalidate iteration, including the first write", () {
    for (final source in [
      [1, 2].lock,
      [1].lock.add(2)
    ]) {
      final view = ModifiableListFromIList(source);
      final it = view.iterator..moveNext();
      view.add(3);
      expect(it.moveNext, throwsConcurrentModificationError);
      expect(
          () => view.removeWhere((x) {
                view.add(4);
                return true;
              }),
          throwsConcurrentModificationError);
      expect(() => view.forEach(view.add), throwsConcurrentModificationError);
    }
  });

  test("failed filtering preserves the unvisited tail", () {
    final view = ModifiableListFromIList([1, 2, 3, 4, 5].lock);
    expect(
        () => view.removeWhere((e) {
              if (e == 4) throw StateError("stop");
              return e.isEven;
            }),
        throwsStateError);
    expect(view, [1, 3, 4, 5]);
  });
  //
  test("Simple Empty Initialization", () {
    expect(ModifiableListFromIList([].lock).isEmpty, isTrue);
    expect(ModifiableListFromIList(null).isEmpty, isTrue);
  });

  test("[]", () {
    final IList<int> ilist = [1, 2, 3].lock;
    final ModifiableListFromIList<int> modifiableListView = ModifiableListFromIList(ilist);
    expect(modifiableListView[0], 1);
    expect(modifiableListView[1], 2);
    expect(modifiableListView[2], 3);
  });

  test("length", () {
    final IList<int> ilist = [1, 2, 3].lock;
    final ModifiableListFromIList<int> modifiableListView = ModifiableListFromIList(ilist);
    expect(modifiableListView.length, 3);
  });

  test("lock", () {
    final IList<int> ilist = [1, 2, 3].lock;
    final ModifiableListFromIList<int> modifiableListView = ModifiableListFromIList(ilist);
    expect(modifiableListView.lock, isA<IList<int>>());
    expect(modifiableListView.lock, [1, 2, 3]);
  });

  test("isEmpty | isNotEmpty", () {
    final IList<int> ilist = [1, 2, 3].lock;
    final ModifiableListFromIList<int> modifiableListView = ModifiableListFromIList(ilist);
    expect(modifiableListView.isEmpty, isFalse);
    expect(modifiableListView.isNotEmpty, isTrue);
  });

  test("[]= operator", () {
    final IList<int> ilist = [1, 2, 3].lock;
    final ModifiableListFromIList<int> modifiableListView = ModifiableListFromIList(ilist);
    modifiableListView[2] = 4;
    expect(modifiableListView.length, 3);
    expect(modifiableListView[2], 4);
  });

  test("length setter", () {
    final IList<int?> nullableIlist = [null, 1, 2, 3].lock;
    final ModifiableListFromIList<int?> modifiableListViewNullable =
        ModifiableListFromIList(nullableIlist);

    // Make it smaller.
    modifiableListViewNullable.length = 2;
    expect(modifiableListViewNullable.length, 2);

    // Make it bigger.
    modifiableListViewNullable.length = 4;
    expect(modifiableListViewNullable.length, 4);

    // ---
    final IList<int> ilist = [1, 2, 3].lock;
    final ModifiableListFromIList<int?> modifiableListView = ModifiableListFromIList(ilist);

    // Make it smaller.
    modifiableListView.length = 2;
    expect(modifiableListView.length, 2);

    // Try to make it bigger, but fails (not nullable)
    expect(() => modifiableListView.length = 4, throwsTypeError);
  });

  test("add", () {
    final IList<int> ilist = [1, 2, 3].lock;
    final ModifiableListFromIList<int> modifiableListView = ModifiableListFromIList(ilist);
    modifiableListView.add(4);
    expect(modifiableListView.length, 4);
    expect(modifiableListView.last, 4);
  });

  test("addAll", () {
    final IList<int> ilist = [1, 2, 3].lock;
    final ModifiableListFromIList<int> modifiableListView = ModifiableListFromIList(ilist);
    modifiableListView.addAll([4, 5]);
    expect(modifiableListView.length, 5);
    expect(modifiableListView[3], 4);
    expect(modifiableListView[4], 5);
  });

  test("remove", () {
    final IList<int> ilist = [1, 2, 3].lock;
    final ModifiableListFromIList<int> modifiableListView = ModifiableListFromIList(ilist);
    modifiableListView.remove(2);
    expect(modifiableListView.length, 2);
    expect(modifiableListView[0], 1);
    expect(modifiableListView[1], 3);
  });
}

class _SequentialSetView extends ListSetView<int> {
  _SequentialSetView(super.set);

  @override
  int operator [](int index) => throw StateError("Unexpected indexed access");
}
