// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections
// ignore_for_file: prefer_const_constructors, prefer_final_locals, prefer_final_in_for_each
import "dart:collection";
import "dart:math";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

void main() {
  //
  test("ranges and searches agree with a list in iteration order", () {
    final source = <int?>{3, null, 1, 2};
    final view = ListSetView(source);
    expect(view.followedBy([5]), [3, null, 1, 2, 5]);
    while (true) {
      final list = source.toList();
      for (var start = -1; start <= list.length + 1; start++) {
        for (final item in [null, 1, 2, 3, 4]) {
          expect(view.indexOf(item, start), list.indexOf(item, start));
        }
        for (var end = -1; end <= list.length + 1; end++) {
          if (start < 0 || end < start || end > list.length) {
            expect(() => view.getRange(start, end), throwsRangeError);
          } else {
            expect(view.getRange(start, end), orderedEquals(list.getRange(start, end)));
          }
        }
      }
      if (source.isEmpty) break;
      source.remove(source.first);
    }
    expect(() => view.first, throwsStateError);
    expect(() => view.last, throwsStateError);
    expect(() => view.single, throwsStateError);
    expect(() => view.reduce((a, b) => a), throwsStateError);
  });

  test("search stops early and ranges are lazy, live and single-pass", () {
    final source = _TrackedSet(List.generate(1000, (i) => i).toSet());
    final view = ListSetView(source);
    final range = view.getRange(5, 500);
    expect(source.reads, 0);
    expect(view.indexOf(2), 2);
    expect(source.reads, 3);
    expect(range.toList(), orderedEquals(Iterable.generate(495, (i) => i + 5)));
    expect(source.reads, lessThanOrEqualTo(503));
    source.source.clear();
    expect(range, isEmpty);
    source.addAll([9, 8, 7, 6, 5, 4]);
    expect(range, [4]);
    final it = view.iterator..moveNext();
    source.add(3);
    expect(it.moveNext, throwsConcurrentModificationError);
    expect(view.contains(3), isTrue);
  });

  test("cast, JSON, live transformations and independent copies", () {
    final source = <Object?>{1, null, "x"};
    final view = ListSetView(source);
    expect(view.cast<Object?>(), same(view));
    final cast = view.cast<int?>();
    expect(cast.first, 1);
    expect(() => cast.last, throwsA(isA<TypeError>()));
    expect(() => cast.add(3), throwsUnsupportedError);
    final lazy = cast.whereType<int>().followedBy([9]);
    final copy = view + [null, 5];
    final indexed = view.asMap();
    source
      ..remove("x")
      ..add(2);
    expect(lazy, [1, 2, 9]);
    expect(copy, [1, null, "x", 5]);
    expect(indexed, {0: 1, 1: null, 2: "x"});
    expect(() => indexed[0] = 9, throwsUnsupportedError);
    final decoded = ListSetView<int?>.fromJson([1, null, 1, 2], (x) => x as int?);
    expect(decoded.toJson((x) => x?.toString()), ["1", null, "2"]);
  });

  test("ordering", () {
    //
    // 1) Regular usage
    var set = ListSetView({1, 10, 50, -2, 8, 20});
    expect(set, [1, 10, 50, -2, 8, 20]);
    expect(set.length, 6);

    // 2) Edge cases
    set = ListSetView({});
    expect(set, []);
    expect(set.length, 0);

    set = ListSetView({2, 1, 3});
    expect(set, [2, 1, 3]);
    expect(set.length, 3);

    set = ListSetView({2, 1, 3});
    expect(set, [2, 1, 3]);
    expect(set.length, 3);
  });

  test("add", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).add(100), throwsUnsupportedError);
  });

  test("addAll", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).addAll([100, 1000]), throwsUnsupportedError);
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).addAll({100, 1000}), throwsUnsupportedError);
  });

  test("any", () {
    final ListSet<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.any((int v) => v == 4), isTrue);
    expect(listSetView.any((int v) => v == 100), isFalse);
  });

  test("containsAll", () {
    final ListSetView<int> listSetView = ListSetView({4, 2, 3, 1});
    expect(listSetView.containsAll([2, 2, 3]), isTrue);
    expect(listSetView.containsAll({1, 2, 3, 4}), isTrue);
    expect(listSetView.containsAll({1, 2, 3, 4}.lock), isTrue);
    expect(listSetView.containsAll({10, 20, 30, 40}), isFalse);
  });

  test("difference", () {
    final ListSetView<int> listSet = ListSetView({4, 2, 3, 1});
    expect(listSet.difference({1, 2, 5}), {3, 4});
    expect(listSet.difference({1, 2, 3, 4}), <int>{});
  });

  test("elementAt", () {
    final ListSetView<int> listSet = ListSetView({4, 2, 3, 1});
    expect(listSet.elementAt(0), 4);
    expect(listSet.elementAt(1), 2);
    expect(listSet.elementAt(2), 3);
    expect(listSet.elementAt(3), 1);
  });

  test("every", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3});
    expect(listSetView.every((int v) => v > 0), isTrue);
    expect(listSetView.every((int v) => v < 0), isFalse);
    expect(listSetView.every((int v) => v != 4), isTrue);
  });

  test("expand", () {
    final ListSetView<int> iset = ListSetView({1, 2, 3, 4, 5, 6});
    expect(
        iset.expand((int v) => {v, v}),
        // ignore: equal_elements_in_set
        {1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6});
    expect(iset.expand((int v) => <int>{}), <int>{});
  });

  test("cast", () {
    expect(ListSetView({1, 10, 50, -2, 8, 20}).cast<num>(), {1, 10, 50, -2, 8, 20});
  });

  test("clear", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).clear(), throwsUnsupportedError);
  });

  test("remove", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).remove(10), throwsUnsupportedError);
  });

  test("removeAll", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).removeAll({10}), throwsUnsupportedError);
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).removeAll([10]), throwsUnsupportedError);
  });

  test("removeWhere", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).removeWhere((int value) => value == 10),
        throwsUnsupportedError);
  });

  test("retainAll", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).retainAll([10, 50]), throwsUnsupportedError);
  });

  test("retainWhere", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).retainWhere((int value) => value == 10),
        throwsUnsupportedError);
  });

  test("single", () {
    // 1) Regular usage
    expect(ListSetView({10}).single, 10);

    // 2) Exception when more than 1 item
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(() => listSetView.single, throwsStateError);
  });

  test("singleWhere", () {
    // 1) Regular usage
    ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});

    expect(listSetView.singleWhere((int v) => v == 4, orElse: () => 100), 4);
    expect(listSetView.singleWhere((int v) => v == 50, orElse: () => 100), 100);

    // 2) Exception
    listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(() => listSetView.singleWhere((int v) => v < 4, orElse: () => 100), throwsStateError);
  });

  test("skip", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.skip(1), {2, 3, 4, 5, 6});
    expect(listSetView.skip(3), {4, 5, 6});
    expect(listSetView.skip(5), {6});
    expect(listSetView.skip(10), <int>{});
  });

  test("skipWhile", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.skipWhile((int v) => v < 3), {3, 4, 5, 6});
    expect(listSetView.skipWhile((int v) => v < 5), {5, 6});
    expect(listSetView.skipWhile((int v) => v < 6), {6});
    expect(listSetView.skipWhile((int v) => v < 100), <int>{});
  });

  test("take", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.take(0), <int>{});
    expect(listSetView.take(1), {1});
    expect(listSetView.take(3), {1, 2, 3});
    expect(listSetView.take(5), {1, 2, 3, 4, 5});
    expect(listSetView.take(10), {1, 2, 3, 4, 5, 6});
  });

  test("toList", () {
    final ListSetView<int> listSetView = ListSetView({1, 10, 11, 4, 5, 6});
    expect(listSetView.toList()..add(7), [1, 10, 11, 4, 5, 6, 7]);
    expect(listSetView, [1, 10, 11, 4, 5, 6]);
  });

  test("toSet", () {
    final ListSetView<int> listSetView = ListSetView({1, 10, 11, 4, 5, 6});
    expect(listSetView.toSet()..add(7), [1, 10, 11, 4, 5, 6, 7]);
    expect(listSetView, [1, 10, 11, 4, 5, 6]);
  });

  test("takeWhile", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.takeWhile((int v) => v < 3), {1, 2});
    expect(listSetView.takeWhile((int v) => v < 5), {1, 2, 3, 4});
    expect(listSetView.takeWhile((int v) => v < 6), {1, 2, 3, 4, 5});
    expect(listSetView.takeWhile((int v) => v < 100), {1, 2, 3, 4, 5, 6});
  });

  test("union", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4});
    expect(listSetView.union({1}), {1, 2, 3, 4});
    expect(listSetView.union({1, 2, 5}), {1, 2, 3, 4, 5});
  });

  test("where", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.where((int v) => v < 0), <int>{});
    expect(listSetView.where((int v) => v < 3), {1, 2});
    expect(listSetView.where((int v) => v < 5), {1, 2, 3, 4});
    expect(listSetView.where((int v) => v < 100), {1, 2, 3, 4, 5, 6});
  });

  test("whereType", () {
    final numbers = <num>{1, 2, 1.5};
    expect(ListSetView(numbers).whereType<double>(), numbers.whereType<double>());
    expect(ListSetView(<Object?>{1, "two", null}).whereType<String>(), ["two"]);
  });

  test("+", () {
    // 1) Simple example
    expect(ListSetView({1, 2, 3}) + [1, 2, 4], {1, 2, 3, 4});

    // 2) Regular Usage
    expect(ListSetView(<int>{}) + [1, 2], {1, 2});
    expect(ListSetView(<int?>{null}) + [1, 2], {null, 1, 2});
    expect(ListSetView(<int>{1}) + [2, 3], {1, 2, 3});
    expect(ListSetView(<int?>{null, 1, 3}) + [10, 11], {null, 1, 3, 10, 11});
    expect(ListSetView({1, 2, 3, 4}) + [5, 6], {1, 2, 3, 4, 5, 6});

    // 3) Adding nulls
    expect(ListSetView(<int?>{null}) + [null], {null});
    expect(ListSetView(<int?>{null, 1, 3}) + [null], {null, 1, 3});

    // 4) Adding null and an item
    expect(ListSetView(<int?>{null}) + [null, 1], {null, 1});
    expect(ListSetView(<int?>{null, 1, 3}) + [null, 1], {null, 1, 3});
  });

  test("[]", () {
    final ListSetView<String> listSetView = ListSetView({"a", "b", "c"});
    expect(listSetView[0], "a");
    expect(listSetView[1], "b");
    expect(listSetView[2], "c");
    expect(() => listSetView[3], throwsA(isA<RangeError>()));
    expect(() => listSetView[100], throwsA(isA<RangeError>()));
    expect(() => listSetView[-1], throwsA(isA<RangeError>()));
    expect(() => listSetView[-100], throwsA(isA<RangeError>()));
  });

  test("[]=", () {
    final ListSetView<int> view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(() => view[1] = 100, throwsUnsupportedError);
  });

  test("asMap", () {
    expect(ListSetView({"hel", "lo", "there"}).asMap(), isA<Map<int, String>>());
    expect(ListSetView({"hel", "lo", "there"}).asMap(), {0: "hel", 1: "lo", 2: "there"});
  });

  test("getRange", () {
    final ListSetView<String> colors = ListSetView({"red", "green", "blue", "orange", "pink"});
    final Iterable<String> range = colors.getRange(1, 4);
    expect(range, ["green", "blue", "orange"]);
    expect(colors, ["red", "green", "blue", "orange", "pink"]);
  });

  test("fillRange", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).fillRange(1, 3, 100), throwsUnsupportedError);
  });

  test("first setter", () {
    final ListSetView<int> view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(() => view.first = 100, throwsUnsupportedError);
  });

  test("firstWhere", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 10, 6});
    expect(listSetView.firstWhere((int v) => v > 1, orElse: () => 100), 2);
    expect(listSetView.firstWhere((int v) => v > 4, orElse: () => 100), 10);
    expect(listSetView.firstWhere((int v) => v > 100, orElse: () => 100), 100);
  });

  test("lastWhere", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.lastWhere((int v) => v < 2, orElse: () => 100), 1);
    expect(listSetView.lastWhere((int v) => v < 5, orElse: () => 100), 4);
    expect(listSetView.lastWhere((int v) => v < 6, orElse: () => 100), 5);
    expect(listSetView.lastWhere((int v) => v < 7, orElse: () => 100), 6);
    expect(listSetView.lastWhere((int v) => v < 50, orElse: () => 100), 6);
    expect(listSetView.lastWhere((int v) => v < 1, orElse: () => 100), 100);
  });

  test("fold", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.fold(100, (int p, int e) => p * (1 + e)), 504000);
  });

  test("forEach", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    int result = 100;
    listSetView.forEach((int v) => result *= 1 + v);
    expect(result, 504000);
  });

  test("intersection", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4});
    expect(listSetView.intersection({1, 2, 5}), {1, 2});
    expect(listSetView.intersection({10, 20, 50}), <int>{});
  });

  test("isEmpty | isNotEmpty", () {
    expect(ListSetView({}).isEmpty, isTrue);
    expect(ListSetView<String>({}).isEmpty, isTrue);
    expect(ListSetView({1}).isEmpty, isFalse);
    expect(ListSetView({1, 2, 3}).isEmpty, isFalse);
    expect(<int>{}.lock.isEmpty, isTrue);

    expect(ListSetView({}).isNotEmpty, isFalse);
    expect(ListSetView<String>({}).isNotEmpty, isFalse);
    expect(ListSetView({1, 2, 3}).isNotEmpty, isTrue);
    expect(<int>{}.lock.isNotEmpty, isFalse);
  });

  test("join", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.join(","), "1,2,3,4,5,6");
    expect(<int>{}.lock.join(","), "");
  });

  test("lookup", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4});
    expect(listSetView.lookup(1), 1);
    expect(listSetView.lookup(10), isNull);
  });

  test("map", () {
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect({1, 2, 3}.lock.map((int v) => v + 1), {2, 3, 4});
    expect(listSetView.map((int v) => v + 1), {2, 3, 4, 5, 6, 7});
  });

  test("reduce", () {
    // 1) Regular usage
    final ListSetView<int> listSetView = ListSetView({1, 2, 3, 4, 5, 6});
    expect(listSetView.reduce((int p, int e) => p * (1 + e)), 2520);
    expect({5}.lock.reduce((int p, int e) => p * (1 + e)), 5);

    // 2) Exception
    expect(() => ISet().reduce((dynamic p, dynamic e) => p * (1 + (e as num))), throwsStateError);
  });

  test("first, last", () {
    final ListSetView<int> view = ListSetView({10, 1, 50, -2, 8, 20});

    expect(view.first, 10);
    expect(view.last, 20);
  });

  test("setters through List cannot modify the original set", () {
    final source = {1, 2, 3};
    final List<int> view = ListSetView(source);
    expect(() => view.first = 4, throwsUnsupportedError);
    expect(() => view.last = 4, throwsUnsupportedError);
    expect(() => view[1] = 4, throwsUnsupportedError);
    expect(source, orderedEquals([1, 2, 3]));
  });

  test("indexOf", () {
    var listSetView = ListSetView({"do", "re", "mi"});

    // 1) Regular usage
    expect(listSetView.indexOf("re"), 1);
    expect(listSetView.indexOf("re", 2), -1);
    expect(listSetView.indexOf("fa"), -1);

    // 2) Argument error
    expect(listSetView.indexOf("re", -1), 1);
    expect(listSetView.indexOf("re", 4), -1);
  });

  test("indexWhere", () {
    final view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(view.indexWhere((value) => value == 10), 1);
    expect(view.indexWhere((value) => value == 10, 2), -1);
  });

  test("insert", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).insert(1, 100), throwsUnsupportedError);
  });

  test("insertAll", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).insertAll(1, [100, 1000]),
        throwsUnsupportedError);
  });

  test("last setter", () {
    final ListSetView<int> view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(() => view.last = 100, throwsUnsupportedError);
  });

  test("lastIndexOf", () {
    final view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(view.lastIndexOf(-2), 3);
    expect(view.lastIndexOf(-2, 2), -1);
  });

  test("lastIndexWhere", () {
    final view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(view.lastIndexWhere((value) => value == -2), 3);
    expect(view.lastIndexWhere((value) => value == -2, 2), -1);
  });

  test("length setter", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).length = 10, throwsUnsupportedError);
  });

  test("removeAt", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).removeAt(1), throwsUnsupportedError);
  });

  test("removeLast", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).removeLast(), throwsUnsupportedError);
  });

  test("removeRange", () {
    expect(() => ListSetView({1, 10, 50, -2, 8, 20}).removeRange(1, 3), throwsUnsupportedError);
  });

  test("replaceRange", () {
    final ListSetView<int> view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(() => view.replaceRange(1, 3, [100, 1000]), throwsUnsupportedError);
  });

  test("reversed", () {
    final ListSetView<int> view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(view.reversed, allOf(isA<Iterable<int>>(), [20, 8, -2, 50, 10, 1]));
  });

  group("reversed traversal", () {
    for (var size = 0; size <= 6; size++) {
      test("length $size, accessors, iteration and independent copies", () {
        final items = <int?>[null, 2, 1, 5, -1, 8].take(size).toList();
        final source = items.toSet();
        final view = ListSetView(source);
        final reverse = view.reversed;
        final expected = items.reversed.toList();
        expect(reverse.length, size);
        expect(reverse.isEmpty, items.isEmpty);
        expect(reverse.isNotEmpty, items.isNotEmpty);
        expect(reverse, orderedEquals(expected));
        expect(reverse.join(","), expected.join(","));
        if (size == 0) {
          expect(() => reverse.first, throwsStateError);
          expect(() => reverse.last, throwsStateError);
        } else {
          expect(reverse.first, items.last);
          expect(reverse.last, items.first);
        }
        if (size == 1) {
          expect(reverse.single, items.single);
        } else {
          expect(() => reverse.single, throwsStateError);
        }
        for (var i = -1; i <= size; i++) {
          if (i < 0 || i == size) {
            expect(() => reverse.elementAt(i), throwsRangeError);
          } else {
            expect(reverse.elementAt(i), expected[i]);
          }
        }
        for (var i = 0; i <= size; i++) {
          expect(reverse.skip(i).take(2), expected.skip(i).take(2));
        }
        final fixed = reverse.toList(growable: false);
        final copy = reverse.toList();
        expect(fixed, expected);
        expect(copy, expected);
        expect(() => fixed.add(1), throwsUnsupportedError);
        if (size > 0) fixed[0] = 99;
        copy.add(42);
        expect(view, orderedEquals(items));
        source.add(12);
        expect(reverse.first, 12);
        expect(reverse, [12, ...expected]);
        expect(copy, [...expected, 42]);
      });
    }

    test("reuses the iterable with independent iterators and current set order", () {
      final source = SplayTreeSet<int>()..addAll([1, 4, 2, 3]);
      final reverse = ListSet.unsafeView(source).reversed;
      final odds = reverse.where((x) => x.isOdd).map((x) => x * 2);
      final a = reverse.iterator;
      final b = reverse.iterator;
      expect(a.moveNext(), isTrue);
      expect(a.current, 4);
      expect(a.moveNext(), isTrue);
      expect(b.moveNext(), isTrue);
      expect(b.current, 4);
      expect(a.current, 3);
      source
        ..remove(3)
        ..add(5);
      expect(odds, [10, 2]);
      expect(reverse, [5, 4, 2, 1]);
      source.clear();
      expect(reverse, isEmpty);
      expect(odds, isEmpty);
    });

    test("equal but distinct set members keep their identity", () {
      final first = _Value(1);
      final last = _Value(1);
      final source = LinkedHashSet<_Value>.identity()..addAll([first, last]);
      final reverse = ListSetView(source).reversed;
      expect(reverse.first, same(last));
      expect(reverse.last, same(first));
      expect(reverse.toList().first, same(last));
      expect(reverse.toList().last, same(first));
      expect(reverse.length, 2);
    });

    test("casts check only the elements visited in reverse order", () {
      final source = <Object?>{"x", null, 2};
      final view = ListSetView(source).cast<int?>();
      final reverse = view.reversed;
      expect(reverse.length, 3);
      expect(reverse.first, 2);
      expect(reverse.elementAt(1), isNull);
      expect(reverse.take(2), [2, null]);
      expect(reverse.firstWhere((x) => x == null), isNull);
      expect(() => reverse.last, throwsA(isA<TypeError>()));
      expect(() => reverse.elementAt(2), throwsA(isA<TypeError>()));
      expect(() => reverse.toList(), throwsA(isA<TypeError>()));
      final iterator = reverse.iterator;
      expect(iterator.moveNext(), isTrue);
      expect(iterator.moveNext(), isTrue);
      expect(iterator.moveNext, throwsA(isA<TypeError>()));
      expect(view.cast<Object?>().reversed, [2, null, "x"]);
      source.remove("x");
      expect(reverse.toList(), [2, null]);
      final widened = view.cast<num?>().reversed.toList()..add(2.5);
      expect(widened, [2, null, 2.5]);
    });

    for (final grow in [true, false]) {
      for (final after in [1, 3]) {
        test("length change after $after steps, grow $grow", () {
          final source = {1, 2, 3};
          final reverse = ListSetView(source).reversed;
          final iterator = reverse.iterator;
          for (var i = 0; i < after; i++) {
            expect(iterator.moveNext(), isTrue);
          }
          if (grow) {
            source.add(4);
          } else {
            source.remove(2);
          }
          expect(iterator.moveNext, throwsConcurrentModificationError);
          expect(reverse, source.toList().reversed);
        });
      }
    }

    test("consumer exceptions stop traversal without affecting future iterations", () {
      final source = {1, 2, 3};
      final reverse = ListSetView(source).reversed;
      final error = StateError("consumer");
      final seen = <int>[];
      expect(
          () => reverse.forEach((value) {
                seen.add(value);
                if (value == 2) throw error;
              }),
          throwsA(same(error)));
      expect(seen, [3, 2]);
      expect(reverse, [3, 2, 1]);
    });

    test("lazy construction and at most one source traversal per iteration", () {
      final source = _TrackedSet(List.generate(10000, (i) => i).toSet());
      final reverse = ListSetView(source).reversed;
      final iterator = reverse.iterator;
      expect(reverse.length, 10000);
      expect(reverse.isEmpty, isFalse);
      expect(reverse.take(0), isEmpty);
      expect(source.reads, 0);
      source.add(10000);
      var n = 10000;
      while (iterator.moveNext()) {
        expect(iterator.current, n--);
      }
      expect(n, -1);
      expect(source.reads, 10001);
      source.reads = 0;
      expect(reverse.last, 0);
      expect(source.reads, 1);
      source.reads = 0;
      final copy = reverse.toList();
      expect(copy.length, 10001);
      expect(copy.first, 10000);
      expect(source.reads, 10001);
    });
  });

  test("reversedView", () {
    // TODO: Complete specification
    final ListSetView<int> view = ListSetView({1, 10, 50, -2, 8, 20});
//    expect(view.reversedView, allOf(isA<ListSetView<int>>(), [20, 8, -2, 50, 10, 1]));
    expect(() => view.reversedView, throwsUnsupportedError);
  });

  test("setAll", () {
    final ListSetView<int> view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(() => view.setAll(1, [100, 1000]), throwsUnsupportedError);
  });

  test("setRange", () {
    final ListSetView<int> view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(() => view.setRange(1, 3, [100, 1000]), throwsUnsupportedError);
  });

  test("shuffle", () {
    final ListSetView<int> view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(() => view.shuffle(Random(0)), throwsUnsupportedError);
  });

  test("sort", () {
    final view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(() => view.sort(), throwsUnsupportedError);
    expect(() => view.sort((a, b) => fail("Unexpected comparison")), throwsUnsupportedError);
  });

  test("sublist", () {
    final view = ListSetView({1, 10, 50, -2, 8, 20});
    expect(view.sublist(1, 3), [10, 50]);
    expect(view.sublist(3), [-2, 8, 20]);
  });

  group("ListSetView searches and sublists", () {
    for (var size = 0; size <= 6; size++) {
      final items = <int?>[null, 0, -1, 4, 3, 2].take(size).toList();

      test("length $size, all predicates and starting positions", () {
        final List<int?> view = ListSetView(items.toSet());
        for (var mask = 0; mask < 1 << size; mask++) {
          for (var start = -2; start <= size + 2; start++) {
            final expected = <int?>[];
            final actual = <int?>[];
            bool matches(int? x) => mask & (1 << items.indexOf(x)) != 0;
            bool reference(int? x) {
              expected.add(x);
              return matches(x);
            }

            bool predicate(int? x) {
              actual.add(x);
              return matches(x);
            }

            final reason = "mask $mask, start $start";
            expect(view.indexWhere(predicate, start), items.indexWhere(reference, start),
                reason: reason);
            expect(actual, expected, reason: reason);
            expected.clear();
            actual.clear();
            expect(view.lastIndexWhere(predicate, start),
                items.lastIndexWhere(reference, min(start, size - 1)),
                reason: reason);
            expect(actual, expected, reason: reason);
          }
          bool testItem(int? e) => mask & (1 << items.indexOf(e)) != 0;
          expect(view.indexWhere(testItem), items.indexWhere(testItem));
          expect(view.lastIndexWhere(testItem), items.lastIndexWhere(testItem));
          expect(view.lastIndexWhere(testItem, null), items.lastIndexWhere(testItem));
        }
      });

      test("length $size, lastIndexOf with absent and nullable values", () {
        final view = ListSetView(items.toSet());
        for (final item in [null, ...items, 99]) {
          expect(view.lastIndexOf(item), items.lastIndexOf(item));
          expect(view.lastIndexOf(item, null), items.lastIndexOf(item));
          for (var start = -2; start <= size + 2; start++) {
            expect(view.lastIndexOf(item, start), items.lastIndexOf(item, start));
          }
        }
      });

      test("length $size, every sublist is growable and independent", () {
        final source = items.toSet();
        final view = ListSetView(source);
        for (var start = -1; start <= size + 1; start++) {
          if (start < 0 || start > size) {
            expect(() => view.sublist(start), throwsRangeError);
          } else {
            expect(view.sublist(start), items.sublist(start));
            expect(view.sublist(start, null), items.sublist(start));
          }
          for (var end = -1; end <= size + 1; end++) {
            if (start < 0 || end < start || end > size) {
              expect(() => view.sublist(start, end), throwsRangeError);
              continue;
            }
            final copy = view.sublist(start, end);
            expect(copy, items.sublist(start, end));
            copy
              ..add(7)
              ..add(null)
              ..[0] = 8;
            expect(copy.first, 8);
            expect(view, orderedEquals(items));
          }
        }
        final copy = view.sublist(0);
        source
          ..clear()
          ..add(100);
        expect(copy, items);
        expect(view.sublist(0), [100]);
      });
    }

    test("set equality can distinguish elements equal in a List", () {
      final first = _Value(1);
      final last = _Value(1);
      final source = LinkedHashSet<_Value>.identity()..addAll([first, _Value(2), last]);
      final view = ListSetView(source);
      expect(view.contains(_Value(1)), isFalse);
      expect(view.lastIndexOf(_Value(1)), 2);
      expect(view.lastIndexOf(_Value(1), 1), 0);
      expect(view.lastIndexOf(_Value(3)), -1);
      expect(view.indexWhere((item) => identical(item, last)), 2);
      expect(view.lastIndexWhere((item) => identical(item, first)), 0);
      final copy = view.sublist(0);
      expect(copy.first, same(first));
      expect(copy.last, same(last));
    });

    test("custom iteration order and edits between searches", () {
      final source = SplayTreeSet<int>((a, b) => b.compareTo(a))..addAll([2, 4, 1, 3]);
      final view = ListSet.unsafeView(source);
      expect(view.indexWhere((x) => x.isOdd), 1);
      expect(view.lastIndexOf(2), 2);
      expect(view.lastIndexWhere((x) => x.isOdd), 3);
      expect(view.sublist(1, 3), [3, 2]);
      source
        ..remove(4)
        ..add(0);
      expect(view.indexWhere((x) => x.isOdd), 0);
      expect(view.lastIndexOf(2), 1);
      expect(view.lastIndexWhere((x) => x.isOdd), 2);
      expect(view.sublist(1, 3), [2, 1]);
    });

    test("casts check only elements reached in search order or copied", () {
      final source = <Object?>{"x", 1, null, 2, "y"};
      final original = ListSetView(source);
      final view = original.cast<int?>();
      expect(view.indexWhere((x) => x == null, 1), 2);
      expect(view.lastIndexWhere((x) => x == 1, 3), 1);
      expect(view.lastIndexOf(null, 3), 2);
      expect(view.lastIndexOf(2, -1), -1);
      expect(view.sublist(1, 4), [1, null, 2]);
      expect(view.sublist(0, 0), isEmpty);
      expect(() => view.indexWhere((_) => true), throwsA(isA<TypeError>()));
      expect(() => view.lastIndexWhere((_) => true), throwsA(isA<TypeError>()));
      expect(() => view.lastIndexOf(1), throwsA(isA<TypeError>()));
      expect(() => view.lastIndexOf(9, 2), throwsA(isA<TypeError>()));
      expect(() => view.sublist(1), throwsA(isA<TypeError>()));
      expect(() => view.sublist(1, 6), throwsRangeError);
      expect(view.cast<Object?>().sublist(0), source.toList());
      source
        ..remove("x")
        ..remove("y");
      expect(view.lastIndexWhere((_) => true), 2);
      expect(view.lastIndexOf(null), 1);
      expect(view.sublist(0), [1, null, 2]);
    });

    test("sublist uses the declared element type of a widened view", () {
      final view = ListSetView<num>(<int>{1, 2, 3});
      expect(view.sublist(1)..add(1.5), [2, 3, 1.5]);
      expect(view.sublist(0, 0)..add(1.5), [1.5]);
      expect(ListSetView({1, 2}).cast<num>().sublist(0)..add(1.5), [1, 2, 1.5]);
    });

    for (final backwards in [false, true]) {
      test("callback exceptions stop immediately, backwards $backwards", () {
        final view = ListSetView({1, 2, 3, 4});
        final error = StateError("stop");
        final visited = <int>[];
        bool predicate(int x) {
          visited.add(x);
          if (x == 2) throw error;
          return false;
        }

        expect(() => backwards ? view.lastIndexWhere(predicate) : view.indexWhere(predicate),
            throwsA(same(error)));
        expect(visited, backwards ? [4, 3, 2] : [1, 2]);
        expect(view.sublist(0), [1, 2, 3, 4]);
      });

      for (final match in [true, false]) {
        test("concurrent size change, backwards $backwards, predicate returns $match", () {
          final source = {1, 2, 3};
          final view = ListSetView(source);
          bool mutate(int x) {
            source.remove(x);
            return match;
          }

          expect(() => backwards ? view.lastIndexWhere(mutate) : view.indexWhere(mutate),
              throwsConcurrentModificationError);
          expect(view.sublist(0), backwards ? [1, 2] : [2, 3]);
        });
      }
    }

    test("work is bounded by the requested prefix, even on large sources", () {
      final source = _TrackedSet(List.generate(10000, (i) => i).toSet());
      final view = ListSetView(source);
      expect(view.indexWhere((_) => true, 10000), -1);
      expect(view.lastIndexOf(1, -1), -1);
      expect(view.lastIndexWhere((_) => true, -1), -1);
      expect(view.sublist(9000, 9000), isEmpty);
      expect(() => view.sublist(9000, 10001), throwsRangeError);
      expect(source.reads, 0);
      expect(view.indexWhere((x) => x == 5, 3), 5);
      expect(source.reads, 6);
      source.reads = 0;
      expect(view.lastIndexOf(3, 7), 3);
      expect(source.reads, 8);
      source.reads = 0;
      expect(view.lastIndexWhere((x) => x == 2, 5), 2);
      expect(source.reads, 6);
      source.reads = 0;
      expect(view.sublist(4, 7), [4, 5, 6]);
      expect(source.reads, 7);
      source.reads = 0;
      expect(view.lastIndexWhere((x) => x == 0, 10000), 0);
      expect(source.reads, 10000);
    });
  });
}

class _Value {
  final int value;
  _Value(this.value);

  @override
  bool operator ==(Object other) => other is _Value && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

class _TrackedSet extends SetBase<int> {
  final Set<int> source;
  int reads = 0;

  _TrackedSet(this.source);

  @override
  Iterator<int> get iterator => source.map((e) {
        reads++;
        return e;
      }).iterator;

  @override
  int get length => source.length;
  @override
  bool add(int value) => source.add(value);
  @override
  bool remove(Object? value) => source.remove(value);
  @override
  bool contains(Object? value) => source.contains(value);
  @override
  int? lookup(Object? value) => source.lookup(value);
  @override
  Set<int> toSet() => throw StateError("Unexpected copy");
  @override
  List<int> toList({bool growable = true}) => throw StateError("Unexpected copy");
}
