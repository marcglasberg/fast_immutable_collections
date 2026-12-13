// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:math";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

void main() {
  void check<T>(ListSet<T> set, List<T> expected) {
    expect(set.length, expected.length);
    expect(set, orderedEquals(expected));
    expect(set.toList(), expected);
    expect(set.toSet(), expected.toSet());
    expect(set.asMap(), expected.asMap());
    expect(set.reversed, expected.reversed);
    expect(set.containsAll(expected), isTrue);
    for (var i = 0; i < expected.length; i++) {
      final item = expected[i];
      expect(set.contains(item), isTrue);
      expect(set.lookup(item), same(item));
      expect(set[i], same(item));
      expect(set.elementAt(i), same(item));
      expect(set.indexOf(item), i);
      expect(set.lastIndexOf(item), i);
    }
  }

  for (final factory in ["empty", "of"]) {
    test("ListSet.$factory setters follow the errors of an empty list", () {
      final empty = factory == "empty" ? ListSet<int>.empty() : ListSet<int>.of([]);
      expect(() => empty.first = 1, throwsStateError);
      expect(() => empty.last = 1, throwsStateError);
      expect(() => empty[0] = 1, throwsRangeError);
      expect(() => empty[-1] = 1, throwsRangeError);
      check(empty, <int>[]);
    });
  }

  for (var size = 1; size <= 6; size++) {
    test("length $size, all positions, duplicates, nulls and invalid indices", () {
      final items = <int?>[null, 1, 2, 3, 4, 5].take(size).toList();
      for (var index = -1; index <= size; index++) {
        for (final value in [...items, 0, -1]) {
          for (final mode in ["index", if (index == 0) "first", if (index == size - 1) "last"]) {
            final set = ListSet.of(items);
            final expected = items.toList();
            void assign() {
              if (mode == "first") {
                set.first = value;
              } else if (mode == "last") {
                set.last = value;
              } else {
                set[index] = value;
              }
            }

            if (index < 0 || index >= size) {
              expect(assign, throwsRangeError);
            } else if (items.contains(value) && items[index] != value) {
              expect(
                  assign,
                  throwsA(
                      isA<ArgumentError>().having((e) => e.invalidValue, "invalidValue", value)));
            } else {
              assign();
              expected[index] = value;
            }
            check(set, expected);
            for (final item in [...items, value]) {
              expect(set.contains(item), expected.contains(item));
            }
          }
        }
      }
    });
  }

  test("replacing equal objects changes identity everywhere", () {
    final a = _Item(1);
    final b = _Item(2);
    final replacement = _Item(1);
    final set = ListSet.of([a, b, replacement]);
    final reverse = set.reversedView;
    final indexed = set.asMap();
    final copy = set.toList();
    set.first = replacement;
    expect(set.lookup(a), same(replacement));
    expect(indexed[0], same(replacement));
    expect(reverse.last, same(replacement));
    expect(copy.first, same(a));
    expect(() => reverse.first = a, throwsArgumentError);
    check(set, [replacement, b]);
    reverse.last = a;
    expect(set.lookup(replacement), same(a));
    check(set, [a, b]);
  });

  test("views remain live across sorting, shuffling and writes through either end", () {
    final source = [3, 1, 2, 1, 4];
    final set = ListSet.of(source, sort: true);
    final reverse = set.reversedView;
    final cast = reverse.cast<num>();
    final values = set.map((x) => x * 2);
    final range = set.getRange(1, 4);
    final list = [1, 2, 3, 4];
    set.shuffle(Random(5));
    list.shuffle(Random(5));
    cast.first = 11;
    list.last = 11;
    reverse[2] = 12;
    list[1] = 12;
    set.last = 13;
    list.last = 13;
    cast.last = 14;
    list.first = 14;
    check(set, list);
    check(reverse, list.reversed.toList());
    expect(values, list.map((x) => x * 2));
    expect(range, list.skip(1));
    expect(set.contains(11), isFalse);
    expect(source, [3, 1, 2, 1, 4]);
    reverse.sort();
    list.sort((a, b) => b.compareTo(a));
    check(set, list);
  });

  test("overwriting a value during iteration does not invalidate a fixed-size list", () {
    final set = ListSet.of([1, 2, 3]);
    final seen = <int>[];
    for (final item in set) {
      seen.add(item);
      if (item == 1) set.last = 4;
    }
    expect(seen, [1, 2, 4]);
    check(set, [1, 2, 4]);
  });

  test("widened views check the original type before changing membership", () {
    final set = ListSet.of([1, 2, 3]);
    final wide = set.cast<num>();
    expect(() => wide[1] = 2.5, throwsA(isA<TypeError>()));
    expect(() => wide.first = 1.5, throwsA(isA<TypeError>()));
    expect(() => wide.reversedView.first = 3.5, throwsA(isA<TypeError>()));
    expect(() => wide.last = 2, throwsArgumentError);
    check(set, [1, 2, 3]);
    wide[1] = 4;
    wide.reversedView.last = 5;
    wide.cast<int>().last = 6;
    check(set, [5, 4, 6]);
  });

  test("narrowed casts can replace unreadable elements and recast", () {
    final set = ListSet<Object?>.of(["first", null, 3, "last"]);
    final narrow = set.cast<int>();
    expect(() => narrow.first, throwsA(isA<TypeError>()));
    expect(() => narrow[1] = 3, throwsArgumentError);
    expect(set.contains(null), isTrue);
    narrow.first = 1;
    narrow[1] = 2;
    narrow.reversedView.first = 4;
    check(narrow, [1, 2, 3, 4]);
    expect(set.contains(null), isFalse);
    expect(set.contains("first"), isFalse);
    expect(set.contains("last"), isFalse);
    narrow.cast<Object?>().last = null;
    check(set, [1, 2, 3, null]);
  });

  test("NaN can be removed without leaving a stale member in the set", () {
    final set = ListSet<double>.of([double.nan, 1.5]);
    final reverse = set.reversedView;
    set.first = 3.5;
    check(set, [3.5, 1.5]);
    expect(set.union({}).length, 2);
    reverse.first = double.nan;
    expect(set.last.isNaN, isTrue);
    reverse.first = 2.5;
    check(set, [3.5, 2.5]);
    expect(set.union({}).length, 2);
  });

  test("failed hashing during insertion restores the previous member", () {
    final a = _Item(1);
    final b = _Item(2);
    final set = ListSet.of([a, b]);
    final error = StateError("hash");
    var calls = 0;
    final invalid = _Item(3, onHash: () {
      if (++calls == 2) throw error;
    });
    expect(() => set.first = invalid, throwsA(same(error)));
    check(set, [a, b]);
    expect(set.contains(_Item(3)), isFalse);
    set.first = _Item(4);
    expect(set.contains(a), isFalse);
  });

  test("writes use hashing without scanning the list", () {
    var comparisons = 0;
    final items = List.generate(10000, (i) => _Item(i, onCompare: () => comparisons++));
    final set = ListSet.of(items);
    comparisons = 0;
    set[5000] = _Item(10001);
    set.first = _Item(10002);
    set.last = _Item(10003);
    expect(() => set.first = _Item(9998), throwsArgumentError);
    expect(comparisons, lessThan(100));
    expect(set.contains(items[5000]), isFalse);
    expect(set.length, 10000);
  });
}

class _Item {
  final int id;
  final void Function()? onHash;
  final void Function()? onCompare;
  _Item(this.id, {this.onHash, this.onCompare});

  @override
  int get hashCode {
    onHash?.call();
    return id;
  }

  @override
  bool operator ==(Object other) {
    onCompare?.call();
    return other is _Item && id == other.id;
  }
}
