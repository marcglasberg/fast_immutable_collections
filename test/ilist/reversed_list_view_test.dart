// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections
// ignore_for_file: prefer_const_constructors, prefer_final_locals, prefer_final_in_for_each
// ignore_for_file: unnecessary_type_check
import "dart:collection";
import "dart:math";
import "dart:typed_data";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

void main() {
  //
  test("reversedView preserves the backing list's element type", () {
    final list = [1, 2];
    final List<int?> view = list.reversedView;
    expect(() => view.addAll([null, 3]), throwsA(isA<TypeError>()));
    expect(list, [1, 2]);
  });

  test("reversedView runtime type", () {
    expect([].reversed is Iterable, isTrue);
    expect([].reversed is List, isFalse);
    expect([].reversedView is List, isTrue);
    expect([1].reversedView is List<int>, isTrue);
  });

  test("reversedView | single, first, last, length", () {
    // 1) single

    expect(() => [].reversedView.single, throwsStateError);
    expect(() => [1, 2].reversedView.single, throwsStateError);
    expect([1].reversedView.single, 1);

    // 2) first | last

    var list = [0, 1, 2, 3, 3, 4];
    var reversed = list.reversedView;

    expect(reversed.first, 4);

    expect(reversed.last, 0);

    expect(() => [].reversedView.first, throwsStateError);
    expect(() => [].reversedView.last, throwsStateError);

    // 3) length

    expect(reversed.length, 6);

    // 4) length, first and  last setters

    reversed.first = 100;
    expect(reversed.first, 100);

    reversed.last = 500;
    expect(reversed.last, 500);
  });

  test("reversedView | set length", () {
    var list = [0, 1, 2, 3, 4, 5, 6];
    var reversed = list.reversedView;

    reversed.length = 4;
    expect(reversed, [6, 5, 4, 3]);
    expect(list, [3, 4, 5, 6]);
  });

  test("reversedView.indexWhere", () {
    var list = [0, 1, 2, 3, 3, 4];
    var reversed = list.reversedView;

    expect(reversed.indexWhere((i) => i == 0), 5);
    expect(reversed.indexWhere((i) => i == 1), 4);
    expect(reversed.indexWhere((i) => i == 2), 3);
    expect(reversed.indexWhere((i) => i == 3), 1);
    expect(reversed.indexWhere((i) => i == 4), 0);
    expect(reversed.indexWhere((i) => i == 5), -1);
    expect(reversed.indexWhere((i) => i == 4, 1), -1);
  });

  test("reversedView.lastIndexWhere", () {
    var list = [0, 1, 2, 3, 3, 4];
    var reversed = list.reversedView;

    expect(reversed.lastIndexWhere((i) => i == 0), 5);
    expect(reversed.lastIndexWhere((i) => i == 1), 4);
    expect(reversed.lastIndexWhere((i) => i == 2), 3);
    expect(reversed.lastIndexWhere((i) => i == 3), 2);
    expect(reversed.lastIndexWhere((i) => i == 4), 0);
    expect(reversed.lastIndexWhere((i) => i == 5), -1);

    expect(reversed.lastIndexWhere((i) => i == 0, 1), -1);
  });

  test("reversedView.+", () {
    List<int> list1 = [1, 2, 3].reversedView;
    expect(list1 + [4, 5, 6], [3, 2, 1, 4, 5, 6]);
    expect(list1 + [4], [3, 2, 1, 4]);

    List<int?> list2 = <int?>[1, 2, 3].reversedView;
    expect(list2 + [4, 5, 6], [3, 2, 1, 4, 5, 6]);
    expect(list2 + [4], [3, 2, 1, 4]);
    expect(list2 + [null], [3, 2, 1, null]);
  });

  test("reversedView.[]", () {
    const List<int> list = [0, 1, 2, 3, 4];
    final List<int> reversed = list.reversedView;

    expect(reversed[0], 4);
    expect(reversed[1], 3);
    expect(reversed[2], 2);
    expect(reversed[3], 1);
    expect(reversed[4], 0);
    expect(() => reversed[5], throwsRangeError);
  });

  test("reversedView.[]=", () {
    List<int> list = [1, 2, 3].reversedView;

    expect(() => list[-100] = 10, throwsRangeError);
    expect(() => list[-1] = 10, throwsRangeError);
    expect(() => list[100] = 10, throwsRangeError);
    expect(() => list[3] = 10, throwsRangeError);

    list[0] = 10;
    expect(list, [10, 2, 1]);
    list[1] = 10;
    expect(list, [10, 10, 1]);
    list[2] = 10;
    expect(list, [10, 10, 10]);
  });

  test("reversedView.add", () {
    List<int?> reversed = <int?>[1, 2, 3].reversedView;

    reversed.add(1);
    expect(reversed, [3, 2, 1, 1]);

    reversed.add(null);
    expect(reversed, [3, 2, 1, 1, null]);

    reversed = <int?>[null].reversedView;
    reversed.add(1);
    expect(reversed, <int?>[null, 1]);

    reversed = [null, 1, null, 2].reversedView;
    reversed.add(10);
    expect(reversed, <int?>[2, null, 1, null, 10]);
  });

  test("reversedView.addAll", () {
    List<int?> reversed = <int?>[1, 2, 3].reversedView;

    reversed.addAll([1, 2]);
    expect(reversed, [3, 2, 1, 1, 2]);

    reversed.addAll([1, null]);
    expect(reversed, [3, 2, 1, 1, 2, 1, null]);

    reversed = <int?>[null].reversedView;
    reversed.addAll([1, 2]);
    expect(reversed, <int?>[null, 1, 2]);

    reversed = [null, 1, null, 2].reversedView;
    reversed.addAll([10, 11]);
    expect(reversed, <int?>[2, null, 1, null, 10, 11]);
  });

  test("reversedView.elementAt", () {
    const List<int> list = [0, 1, 2, 3, 4];
    final List<int> reversed = list.reversedView;

    expect(reversed.elementAt(0), 4);
    expect(reversed.elementAt(1), 3);
    expect(reversed.elementAt(2), 2);
    expect(reversed.elementAt(3), 1);
    expect(reversed.elementAt(4), 0);
    expect(() => reversed.elementAt(5), throwsRangeError);
  });

  test("reversedView.any", () {
    final List<int> reversed = [0, 1, 2, 3, 4].reversedView;

    expect(reversed.any((i) => i == 2), isTrue);
    expect(reversed.any((i) => i == 5), isFalse);
  });

  test("reversedView.asMap", () {
    expect([1, 2, 3].reversedView.asMap(), {0: 3, 1: 2, 2: 1});
  });

  test("reversedView.cast", () {
    const TypeMatcher<TypeError> isTypeError = TypeMatcher<TypeError>();
    final Matcher throwsTypeError = throwsA(isTypeError);

    final List<int> reversed = [1, 2, 3].reversedView;
    expect(reversed.cast<num>(), allOf(isA<List<num>>(), <num>[3, 2, 1]));
    final strings = reversed.cast<String>();
    expect(() => strings.first, throwsTypeError);
  });

  test("reversedView.clear", () {
    final List<int> reversed = [0, 1, 2, 3, 4].reversedView;
    expect(reversed, [4, 3, 2, 1, 0]);
    expect(reversed.isEmpty, isFalse);
    reversed.clear();
    expect(reversed, []);
    expect(reversed.isEmpty, isTrue);
  });

  test("reversedView.contains", () {
    final List<int> reversed = [0, 1, 2, 3, 4].reversedView;

    expect(reversed.contains(0), isTrue);
    expect(reversed.contains(1), isTrue);
    expect(reversed.contains(2), isTrue);
    expect(reversed.contains(3), isTrue);
    expect(reversed.contains(4), isTrue);
    expect(reversed.contains(5), isFalse);
    final Iterable<Object?> objects = reversed;
    expect(objects.contains(null), isFalse);
    expect(objects.contains("1"), isFalse);
  });

  test("reversedView.every", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.every((int v) => v > 0), isTrue);
    expect(reversed.every((int v) => v < 0), isFalse);
    expect(reversed.every((int v) => v != 4), isFalse);
  });

  test("reversedView.expand", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.expand((int v) => [v, v]),
        allOf(isA<Iterable<int>>(), [6, 6, 5, 5, 4, 4, 3, 3, 2, 2, 1, 1]));
    expect(reversed.expand((int v) => <int>[]), allOf(isA<Iterable<int>>(), <int>[]));
  });

  test("reversedView.fillRange", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6, 7, 8, 9].reversedView;
    reversed.fillRange(2, 5, -1);
    expect(reversed, [9, 8, -1, -1, -1, 4, 3, 2, 1]);
  });

  test("reversedView.firstWhere", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.firstWhere((int v) => v <= 1, orElse: () => 100), 1);
    expect(reversed.firstWhere((int v) => v < 5, orElse: () => 100), 4);
    expect(reversed.firstWhere((int v) => v > 5, orElse: () => 100), 6);
    expect(reversed.firstWhere((int v) => v > 6, orElse: () => 100), 100);
  });

  test("reversedView.fold", () {
    expect([1, 2, 3, 4, 5, 6].reversedView.fold(100, (int p, int e) => p * (1 + e)), 504000);
  });

  test("reversedView.followedBy", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.followedBy([7, 8]), [6, 5, 4, 3, 2, 1, 7, 8]);
    expect(reversed.followedBy(<int>[].lock.add(7).addAll([8, 9])), [6, 5, 4, 3, 2, 1, 7, 8, 9]);
  });

  test("reversedView.forEach", () {
    int result = 100;
    [1, 2, 3, 4, 5, 6].reversedView.forEach(((int v) => result *= 1 + v));
    expect(result, 504000);
  });

  test("reversedView.getRange", () {
    final List<String> colors = ["red", "green", "blue", "orange", "pink"].reversedView;
    expect(colors, ["pink", "orange", "blue", "green", "red"]);
    expect(colors.getRange(1, 4), ["orange", "blue", "green"]);

    expect(() => colors.getRange(1, 400), throwsRangeError);
    expect(() => colors.getRange(4, 1), throwsRangeError);
  });

  test("reversedView.indexOf", () {
    //
    var list = ["do", "re", "mi", "re"];
    var reversed = list.reversedView;

    // 1) Regular usage
    expect(reversed.indexOf("fa"), -1);
    expect(reversed.indexOf("do"), 3);
    expect(reversed.indexOf("re"), 0);
    expect(reversed.indexOf("re", 1), 2);

    // 2) Wrong start
    expect(list.indexOf("do", -1), 0);
    expect(reversed.indexOf("re", -1), 0);
    expect(list.indexOf("do", -10), 0);
    expect(reversed.indexOf("re", -10), 0);
    expect(list.indexOf("do", 100), -1);
    expect(reversed.indexOf("re", 100), -1);
  });

  test("reversedView.lastIndexOf", () {
    var list = ["re", "mi", "re", "do"];
    var reversed = list.reversedView;

    // 1) Regular usage
    expect(reversed.lastIndexOf("fa"), -1);
    expect(reversed.lastIndexOf("do"), 0);
    expect(reversed.lastIndexOf("re"), 3);
    expect(reversed.lastIndexOf("re", 0), -1);
    expect(reversed.lastIndexOf("re", 1), 1);
    expect(reversed.lastIndexOf("re", 2), 1);
    expect(reversed.lastIndexOf("re", 3), 3);

    // 2) Wrong start
    expect(reversed.lastIndexOf("fa", 10), -1);
    expect(reversed.lastIndexOf("fa", -10), -1);
    expect(reversed.lastIndexOf("do", 10), 0);
    expect(reversed.lastIndexOf("do", -10), -1);
  });

  test("reversedView.insert", () {
    final List<String> reversed = ["do", "re", "mi", "re"].reversedView;
    reversed.insert(2, "fa");

    expect(reversed, ["re", "mi", "fa", "re", "do"]);
  });

  test("reversedView.insertAll", () {
    List<String> reversed = ["do", "re", "mi", "re"].reversedView;
    reversed.insertAll(2, ["fa"]);
    expect(reversed, ["re", "mi", "fa", "re", "do"]);

    reversed = ["do", "re", "mi", "re"].reversedView;
    reversed.insertAll(2, ["fa", "sol"]);
    expect(reversed, ["re", "mi", "fa", "sol", "re", "do"]);
  });

  test("reversedView || isEmpty | isNotEmpty", () {
    expect([].reversedView, isEmpty);
    expect([1].reversedView, isNotEmpty);
  });

  test("reversedView.iterator", () {
    const List<int> list = [0, 1, 2, 3, 4];
    final List<int> reversed = list.reversedView;
    var iter = reversed.iterator;

    // Throws before first moveNext().
    expect(() => iter.current, throwsA(anything));

    expect(iter.moveNext(), isTrue);
    expect(iter.current, reversed[0]);

    expect(iter.moveNext(), isTrue);
    expect(iter.current, reversed[1]);

    expect(iter.moveNext(), isTrue);
    expect(iter.current, reversed[2]);

    expect(iter.moveNext(), isTrue);
    expect(iter.current, reversed[3]);

    expect(iter.moveNext(), isTrue);
    expect(iter.current, reversed[4]);

    expect(iter.moveNext(), isFalse);

    // Throws after last moveNext().
    expect(() => iter.current, throwsA(anything));
  });

  test("reversedView.join", () {
    expect([1, 2, 3, 4, 5, 6].reversedView.join(","), "6,5,4,3,2,1");
    expect([].reversedView.join(","), "");
  });

  test("reversedView.lastWhere", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.lastWhere((int v) => v < 2, orElse: () => 100), 1);
    expect(reversed.lastWhere((int v) => v < 5, orElse: () => 100), 1);
    expect(reversed.lastWhere((int v) => v > 1, orElse: () => 100), 2);
    expect(reversed.lastWhere((int v) => v >= 5, orElse: () => 100), 5);
    expect(reversed.lastWhere((int v) => v < 50, orElse: () => 100), 1);
    expect(reversed.lastWhere((int v) => v < 1, orElse: () => 100), 100);
  });

  test("reversedView.map", () {
    expect([1, 2, 3].reversedView.map((int v) => v + 1), [4, 3, 2]);
    expect([1, 2, 3, 4, 5, 6].reversedView.map((int v) => v + 1), [7, 6, 5, 4, 3, 2]);
  });

  test("reversedView.reduce", () {
    // 1) Regular usage
    expect([1, 2, 3, 4, 5, 6].reversedView.reduce((int p, int e) => p * (1 + e)), 4320);
    expect([5].reversedView.reduce((int p, int e) => p * (1 + e)), 5);

    // 2) State Exception
    expect(() => <int>[].reversedView.reduce((a, b) => a + b), throwsStateError);
  });

  test("reversedView.remove", () {
    List<int> reversed = [1, 2, 3].reversedView;

    expect(reversed.remove(2), isTrue);
    expect(reversed, [3, 1]);

    expect(reversed.remove(3), isTrue);
    expect(reversed, [1]);

    expect(reversed.remove(10), isFalse);
    expect(reversed, [1]);

    expect(reversed.remove(1), isTrue);
    expect(reversed, []);

    expect(reversed.remove(10), isFalse);
    expect(reversed, []);
  });

  test("reversedView.removeAt", () {
    final List<String> reversed = ["do", "re", "mi", "re"].reversedView;
    expect(reversed.removeAt(1), "mi");
    expect(reversed, ["re", "re", "do"]);
  });

  test("reversedView.removeLast", () {
    final List<String> reversed = ["do", "re", "mi", "re"].reversedView;
    expect(reversed.removeLast(), "do");
    expect(reversed, ["re", "mi", "re"]);
  });

  test("reversedView.removeRange", () {
    final List<String> reversed = ["do", "re", "mi", "fa", "sol", "la"].reversedView;
    reversed.removeRange(1, 3);
    expect(reversed, ["la", "mi", "re", "do"]);
  });

  test("reversedView.removeWhere", () {
    final List<String> reversed = ["one", "two", "three", "four"].reversedView;
    reversed.removeWhere((String item) => item.length == 3);
    expect(reversed, ["four", "three"]);
  });

  test("reversedView.replaceRange", () {
    final List<String> reversed = ["a", "b", "c", "d", "e", "f"].reversedView;
    reversed.replaceRange(1, 4, ["1", "2"]);
    expect(reversed, ["f", "1", "2", "b", "a"]);
  });

  test("reversedView.retainWhere", () {
    final List<String> reversed = ["one", "two", "three", "four"].reversedView;
    reversed.retainWhere((String item) => item.length == 3);
    expect(reversed, ["two", "one"]);
  });

  test("reversedView.reversed", () {
    final List<String> reversed = ["one", "two", "three", "four"].reversedView;
    expect(reversed.reversed, ["one", "two", "three", "four"]);
  });

  test("reversedView.setAll", () {
    List<int> reversed = [1, 2, 3, 4, 5].reversedView;
    reversed.setAll(0, [-10, -100]);
    expect(reversed, [-10, -100, 3, 2, 1]);

    reversed = [1, 2, 3, 4, 5].reversedView;
    reversed.setAll(1, [-10, -100]);
    expect(reversed, [5, -10, -100, 2, 1]);

    // A single element.
    reversed = [1, 2, 3, 4, 5].reversedView;
    reversed.setAll(2, [-10]);
    expect(reversed, [5, 4, -10, 2, 1]);

    // More than two elements.
    reversed = [1, 2, 3, 4, 5].reversedView;
    reversed.setAll(0, [-10, -100, -1000]);
    expect(reversed, [-10, -100, -1000, 2, 1]);

    reversed = [1, 2, 3, 4, 5].reversedView;
    reversed.setAll(1, [-10, -100, -1000]);
    expect(reversed, [5, -10, -100, -1000, 1]);
  });

  test("reversedView.setAll writes each item before requesting the next", () {
    final list = [1, 2, 3];

    Iterable<int> items() sync* {
      yield 10;
      expect(list[1], 10);
      yield 20;
    }

    list.reversedView.setAll(1, items());
    expect(list, [20, 10, 3]);
  });

  test("reversedView.setAll checks bounds", () {
    final reversed = [1, 2, 3].reversedView;
    reversed.setAll(3, const []);
    expect(() => reversed.setAll(-1, const []), throwsRangeError);
    expect(() => reversed.setAll(4, const []), throwsRangeError);
    expect(() => reversed.setAll(2, [10, 20]), throwsRangeError);
    expect(reversed, [3, 2, 1]);
  });

  test("reversedView.setRange", () {
    List<String> reversed = ["1", "2", "3", "4"].reversedView;
    reversed.setRange(1, 3, ["10", "11", "12"]);
    expect(reversed, ["4", "10", "11", "1"]);

    reversed = ["1", "2", "3", "4"].reversedView;
    reversed.setRange(1, 3, ["10", "11", "12"], 1);
    expect(reversed, ["4", "11", "12", "1"]);
  });

  test("reversedView.shuffle", () {
    for (final seed in [0, 1]) {
      final list = [1, 2, 3, 4, 5, 6, 7, 8, 9];
      final expected = list.toList()..shuffle(Random(seed));
      final view = list.reversedView;
      view.shuffle(Random(seed));
      expect(list, expected);
      expect(view, expected.reversed);
    }
  });

  test("reversedView.singleWhere", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6, 7, 8, 9].reversedView;

    // 1) Regular usage
    expect(reversed.singleWhere((int v) => v == 4, orElse: () => 100), 4);
    expect(reversed.singleWhere((int v) => v == 50, orElse: () => 100), 100);

    // 2) State Exception
    expect(() => reversed.singleWhere((int v) => v < 4, orElse: () => 100), throwsStateError);
  });

  test("reversedView.skip", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;

    expect(reversed.skip(1), [5, 4, 3, 2, 1]);
    expect(reversed.skip(3), [3, 2, 1]);
    expect(reversed.skip(5), [1]);
    expect(reversed.skip(10), <int>[]);
    expect(() => reversed.skip(-1), throwsRangeError);
  });

  test("reversedView.skipWhile", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.skipWhile((int v) => v > 3), [3, 2, 1]);
    expect(reversed.skipWhile((int v) => v >= 5), [4, 3, 2, 1]);
    expect(reversed.skipWhile((int v) => v < 6), [6, 5, 4, 3, 2, 1]);
    expect(reversed.skipWhile((int v) => v < 100), []);
  });

  test("reversedView.sort", () {
    List<int> list = [1, 5, 3, 2, 4, 6];
    List<int> reversed = list.reversedView;

    reversed.sort();
    expect(list, [6, 5, 4, 3, 2, 1]);
    expect(reversed, [1, 2, 3, 4, 5, 6]);

    list.sort();
    expect(list, [1, 2, 3, 4, 5, 6]);
    expect(reversed, [6, 5, 4, 3, 2, 1]);

    // ---

    list = [1, 5, 3, 4, 6];
    reversed = list.reversedView;

    reversed.sort((int a, int b) => a.compareTo(b));
    expect(list, [6, 5, 4, 3, 1]);
    expect(reversed, [1, 3, 4, 5, 6]);

    list.sort((int a, int b) => a.compareTo(b));
    expect(list, [1, 3, 4, 5, 6]);
    expect(reversed, [6, 5, 4, 3, 1]);
  });

  test("reversedView.sublist", () {
    final List<String> colors = ["red", "green", "blue", "orange", "pink"].reversedView;
    expect(colors.sublist(1, 3), ["orange", "blue"]);
    expect(colors.sublist(1), ["orange", "blue", "green", "red"]);
    expect(colors, ["red", "green", "blue", "orange", "pink"].reversed);
  });

  test("reversedView.take", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.take(0), []);
    expect(reversed.take(1), [6]);
    expect(reversed.take(3), [6, 5, 4]);
    expect(reversed.take(5), [6, 5, 4, 3, 2]);
    expect(reversed.take(10), [6, 5, 4, 3, 2, 1]);
    expect(() => reversed.take(-1), throwsRangeError);
    expect(() => reversed.take(-100), throwsRangeError);
  });

  test("reversedView.takeWhile", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.takeWhile((int v) => v < 3), []);
    expect(reversed.takeWhile((int v) => v >= 5), [6, 5]);
    expect(reversed.takeWhile((int v) => v > 1), [6, 5, 4, 3, 2]);
    expect(reversed.takeWhile((int v) => v < 100), [6, 5, 4, 3, 2, 1]);
  });

  test("reversedView.toList", () {
    List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.toList(), [6, 5, 4, 3, 2, 1]);

    reversed.add(7);
    expect(reversed.toList(), [6, 5, 4, 3, 2, 1, 7]);

    List<int> fixedList = reversed.toList(growable: false);
    expect(() => fixedList.add(8), throwsUnsupportedError);
    expect(fixedList.toList(), [6, 5, 4, 3, 2, 1, 7]);
  });

  test("reversedView.toSet", () {
    final List<int> reversed = [1, 2, 2, 3, 4, 4, 5, 6].reversedView;
    expect(reversed.toSet(), allOf(isA<Set<int>>(), {1, 2, 3, 4, 5, 6}));
  });

  test("reversedView.where", () {
    final List<int> reversed = [1, 2, 3, 4, 5, 6].reversedView;
    expect(reversed.where((int v) => v < 0), []);
    expect(reversed.where((int v) => v < 3), [2, 1]);
    expect(reversed.where((int v) => v < 5), [4, 3, 2, 1]);
    expect(reversed.where((int v) => v < 100), [6, 5, 4, 3, 2, 1]);
  });

  test("reversedView.whereType", () {
    // An integer can also be a double when compiled to JavaScript.
    expect(<Object?>[1.2, "two", null, 1.5].reversedView.whereType<double>(), [1.5, 1.2]);
  });

  group("reversedView compared with a growable List", () {
    // Exercise every position, including the boundaries of empty and singleton lists.
    for (int size = 0; size <= 6; size++) {
      final values = List.generate(size, (i) => i + 1);

      void check(String operation, void Function(List<int>) mutate) {
        final expected = values.toList();
        final source = values.reversed.toList();
        final view = source.reversedView;
        mutate(expected);
        mutate(view);
        expect(view, expected, reason: operation);
        expect(source, expected.reversed, reason: "Backing list after $operation");
      }

      test("length $size, resizing", () {
        for (int n = 0; n <= size; n++) {
          check("length = $n", (l) => l.length = n);
        }
        final source = <int?>[...values.reversed];
        final view = source.reversedView;
        view.length = size + 2;
        expect(view, [...values, null, null]);
        expect(source, [null, null, ...values.reversed]);
      });

      test("length $size, search from every start with duplicates", () {
        final expected = values.map((i) => i % 3).toList();
        final view = expected.reversed.toList().reversedView;
        for (int start = -2; start <= size + 2; start++) {
          for (int target = 0; target <= 3; target++) {
            bool matches(int value) => value == target;
            final reason = "target $target, start $start";
            expect(view.indexOf(target, start), expected.indexOf(target, start), reason: reason);
            expect(view.lastIndexOf(target, start), expected.lastIndexOf(target, start),
                reason: reason);
            expect(view.indexWhere(matches, start), expected.indexWhere(matches, start),
                reason: reason);
            // JS arrays can throw beyond the last index. ListBase clamps it.
            expect(view.lastIndexWhere(matches, start),
                expected.lastIndexWhere(matches, min(start, size - 1)),
                reason: reason);
          }
        }
      });

      test("length $size, insertion and removal at every index", () {
        for (int i = 0; i <= size; i++) {
          check("insert($i)", (l) => l.insert(i, 10));
          if (i < size) {
            check("removeAt($i)", (l) => expect(l.removeAt(i), values[i]));
            check("write at $i", (l) => l[i] = -1);
          }
          for (int n = 0; n <= 4; n++) {
            final items = List.generate(n, (j) => 10 + j);
            check("insertAll($i, $items)", (l) => l.insertAll(i, items.where((_) => true)));
          }
        }
      });

      test("length $size, every readable range", () {
        final view = values.reversed.toList().reversedView;
        for (int start = 0; start <= size; start++) {
          expect(view.sublist(start), values.sublist(start));
          for (int end = start; end <= size; end++) {
            final expected = values.sublist(start, end);
            expect(view.getRange(start, end), expected, reason: "getRange($start, $end)");
            expect(view.sublist(start, end), expected, reason: "sublist($start, $end)");
          }
        }
      });

      test("length $size, every writable range", () {
        for (int start = 0; start <= size; start++) {
          for (int end = start; end <= size; end++) {
            final range = "$start, $end";
            final items = List.generate(end - start, (j) => j + 10);
            check("setAll($start, $items)", (l) => l.setAll(start, items));
            check("setRange($range)", (l) => l.setRange(start, end, [-1, ...items, -2], 1));
            check("fillRange($range)", (l) => l.fillRange(start, end, 42));
            check("removeRange($range)", (l) => l.removeRange(start, end));
            for (final replacement in [
              <int>[],
              [10],
              [10, 11, 12]
            ]) {
              check("replaceRange($range, $replacement)",
                  (l) => l.replaceRange(start, end, replacement));
            }
            for (int skip = 0; skip + items.length <= size; skip++) {
              check("setRange($range, self, $skip)", (l) => l.setRange(start, end, l, skip));
              final source = values.reversed.toList();
              final expected = values.toList()..setRange(start, end, source, skip);
              source.reversedView.setRange(start, end, source, skip);
              expect(source, expected.reversed, reason: "setRange($range, backing, $skip)");
            }
          }
        }
      });
    }
  });

  group("reversedView live views and copies", () {
    test("asMap stays live and read-only", () {
      final list = [1, 2];
      final view = list.reversedView;
      final map = view.asMap();
      list.add(3);
      view[1] = 20;
      expect(map, {0: 3, 1: 20, 2: 1});
      expect(() => map[0] = 10, throwsUnsupportedError);
      view.clear();
      expect(map, isEmpty);
    });

    test("getRange, lazy transformations and reversed follow later edits", () {
      final list = [1, 2, 3, 4];
      final view = list.reversedView;
      final range = view.getRange(0, 2);
      final mapped = view.map((v) => v * 2);
      final even = view.where((v) => v.isEven);
      final original = view.reversed;
      expect(range, [4, 3]);
      list.add(6);
      view[1] = 7;
      expect(range, [6, 7]);
      expect(mapped, [12, 14, 6, 4, 2]);
      expect(even, [6, 2]);
      expect(original, [1, 2, 3, 7, 6]);
    });

    test("cast and double reversal share writes in both directions", () {
      final list = <num>[1, 2, 3];
      final view = list.reversedView;
      final ints = view.cast<int>();
      final twice = view.reversedView;
      ints[0] = 10;
      expect(list.last, 10);
      twice.add(4);
      expect(ints, [4, 10, 2, 1]);
      list[0] = 1.5;
      expect(() => ints.last, throwsA(isA<TypeError>()));
    });

    test("sublist, toList, toSet and concatenation are independent", () {
      final list = [1, 2, 1, 3];
      final view = list.reversedView;
      final part = view.sublist(1);
      final copy = view.toList();
      final set = view.toSet();
      final joined = view + [5];
      list.clear();
      expect(part..add(9), [1, 2, 1, 9]);
      expect(copy, [3, 1, 2, 1]);
      expect(set.toList(), [3, 1, 2]);
      expect(joined, [3, 1, 2, 1, 5]);
    });

    test("keys, values and ranges stay live through shrink and regrowth", () {
      final backing = [1, 2, 3, 4];
      final view = backing.reversedView;
      final map = view.asMap();
      final keys = map.keys;
      final values = map.values;
      final range = view.getRange(1, 3);
      backing.length = 1;
      expect(keys, [0]);
      expect(values, [1]);
      expect(map[1], isNull);
      expect(range, isEmpty);
      view.insertAll(0, [5, 6, 7]);
      expect(keys, [0, 1, 2, 3]);
      expect(values, [5, 6, 7, 1]);
      expect(range, [6, 7]);
    });

    test("a reversed source with independent storage is read in its own order", () {
      final source = [1, 2, 3].reversedView;
      final view = [1, 2, 3].reversedView;
      view.insertAll(1, source);
      expect(view, [3, 3, 2, 1, 2, 1]);
      view.replaceRange(2, 4, source);
      expect(view, [3, 3, 3, 2, 1, 2, 1]);
      expect(source, [3, 2, 1]);
    });
  });

  group("reversedView order", () {
    test("sort with duplicates and a descending comparator", () {
      final list = [3, 2, 2, 5, 1];
      final view = list.reversedView;
      view.sort();
      expect(view, [1, 2, 2, 3, 5]);
      view.sort((a, b) => b.compareTo(a));
      expect(view, [5, 3, 2, 2, 1]);
      expect(list, [1, 2, 2, 3, 5]);
    });

    test("remove deletes the first matching occurrence in view order", () {
      final list = <int?>[1, null, 2, 1, null, 3];
      final view = list.reversedView;
      expect(view.remove(1), isTrue);
      expect(view.remove(null), isTrue);
      expect(list, [1, null, 2, 3]);
      final List<Object?> objects = view;
      expect(objects.remove("missing"), isFalse);
    });

    test("fold, reduce, expand and forEach preserve order", () {
      final view = [1, 2, 3].reversedView;
      final seen = <int>[];
      view.forEach(seen.add);
      expect(seen, [3, 2, 1]);
      expect(view.fold<int>(4, (a, b) => 10 * a + b), 4321);
      expect(view.reduce((a, b) => 10 * a + b), 321);
      expect(view.expand((v) => [v, -v]), [3, -3, 2, -2, 1, -1]);
    });

    test("any and every stop at the first decisive value", () {
      final view = [1, 2, 3].reversedView;
      final seen = <int>[];
      bool visit(int value) {
        seen.add(value);
        return value == 2;
      }

      expect(view.any(visit), isTrue);
      expect(seen, [3, 2]);
      seen.clear();
      expect(view.every((v) => !visit(v)), isFalse);
      expect(seen, [3, 2]);
    });

    test("singleWhere visits elements in view order", () {
      final seen = <int>[];
      final result = [1, 2, 3].reversedView.singleWhere((v) {
        seen.add(v);
        return v == 2;
      });
      expect(result, 2);
      expect(seen, [3, 2, 1]);
    });

    for (final retain in [true, false]) {
      test("${retain ? 'retainWhere' : 'removeWhere'} visits elements in view order", () {
        final list = [1, 2, 3, 4];
        final view = list.reversedView;
        final seen = <int>[];
        bool even(int value) {
          seen.add(value);
          return value.isEven;
        }

        if (retain) {
          view.retainWhere(even);
        } else {
          view.removeWhere(even);
        }
        expect(seen, [4, 3, 2, 1]);
        expect(list, retain ? [2, 4] : [1, 3]);
      });
    }
  });

  group("reversedView in-place operations", () {
    test("read operations do not request a second reversed view", () {
      final view = _TrackedList([1, 2, 3]).reversedView;
      expect(view.any((v) => v == 3), isTrue);
      expect(view.every((v) => v > 0), isTrue);
      expect(view.firstWhere((v) => v.isOdd), 3);
      expect(view.lastWhere((v) => v.isOdd), 1);
      expect(view.singleWhere((v) => v.isEven), 2);
      expect(view.where((v) => v.isOdd).map((v) => v + 1), [4, 2]);
      expect(view.skip(1).take(1), [2]);
      expect(view.skipWhile((v) => v > 2).takeWhile((v) => v > 1), [2]);
      expect(view.expand((v) => [v, v]), [3, 3, 2, 2, 1, 1]);
      expect(view.whereType<int>(), [3, 2, 1]);
      expect(view.followedBy([4]), [3, 2, 1, 4]);
      expect(view.fold<int>(0, (a, b) => a + b), 6);
      expect(view.reduce((a, b) => a - b), 0);
      expect(view.join(), "321");
      final seen = <int>[];
      view.forEach(seen.add);
      expect(seen, [3, 2, 1]);
      expect(view.iterator.moveNext(), isTrue);
      expect(view.toList(), [3, 2, 1]);
      expect(view.toSet(), {1, 2, 3});
      expect(view + [4], [3, 2, 1, 4]);
      expect(view.cast<num>().first, 3);
    });

    test("bulk writes accept lists without asking for a copy", () {
      final view = [1, 2, 3].reversedView;
      final items = _TrackedList([8, 9]);
      view.addAll(items);
      expect(view, [3, 2, 1, 8, 9]);
      view.insertAll(1, items);
      expect(view, [3, 8, 9, 2, 1, 8, 9]);
      view.replaceRange(2, 6, items);
      expect(view, [3, 8, 8, 9, 9]);
      view.setRange(0, 2, items);
      expect(view, [8, 9, 8, 9, 9]);
    });

    test("bulk writes consume a single pass without buffering input", () {
      final list = [1, 2, 3];
      final view = list.reversedView;
      Iterable<int> items() sync* {
        yield 8;
        expect(list.last, 8);
        yield 9;
      }

      view.insertAll(1, items());
      expect(view, [3, 8, 9, 2, 1]);
      view.replaceRange(0, 1, items());
      expect(view, [8, 9, 8, 9, 2, 1]);
      view.addAll(items());
      expect(view, [8, 9, 8, 9, 2, 1, 8, 9]);
    });

    test("setRange writes incrementally and stops at end", () {
      final view = [1, 2, 3].reversedView;
      Iterable<int> items() sync* {
        yield 0;
        yield 7;
        expect(view[1], 7);
        yield 8;
        fail("Read past end");
      }

      view.setRange(1, 3, items(), 1);
      expect(view, [3, 7, 8]);
      expect(() => view.setRange(0, 3, [4].where((_) => true)), throwsStateError);
      expect(view, [4, 7, 8]);
    });

    test("self, backing list and sibling view are safe bulk sources", () {
      for (final source in ["self", "backing", "sibling"]) {
        for (int start = 0; start <= 4; start++) {
          for (int end = start; end <= 4; end++) {
            final list = [1, 2, 3, 4];
            final view = list.reversedView;
            final input = switch (source) {
              "self" => view,
              "backing" => list,
              _ => list.reversedView,
            };
            final expected = view.toList()..replaceRange(start, end, input.toList());
            view.replaceRange(start, end, input);
            expect(view, expected, reason: "$source, [$start, $end)");
          }
        }
      }
      final view = [1, 2, 3].reversedView;
      view.addAll(view);
      expect(view, [3, 2, 1, 3, 2, 1]);
    });

    test("insertion rolls back appended items when iteration fails", () {
      final list = [1, 2, 3];
      Iterable<int> items() sync* {
        yield 4;
        throw StateError("Failed to read next item");
      }

      expect(() => list.reversedView.insertAll(1, items()), throwsStateError);
      expect(list, [1, 2, 3]);
    });

    test("self-replacement only grows by the net number of new items", () {
      final list = _TrackedList([1, 2, 3, 4, 5]);
      final view = list.reversedView;
      view.replaceRange(1, 4, view);
      expect(list.additions, 2);
      expect(view, [5, 5, 4, 3, 2, 1, 1]);
      view.setAll(0, list);
      expect(view, [1, 1, 2, 3, 4, 5, 5]);
    });

    test("overlapping setRange remains safe through a cast", () {
      final view = [1, 2, 3, 4].reversedView.cast<num>();
      view.setRange(1, 4, view);
      expect(view, [4, 4, 3, 2]);
    });

    test("bulk edits and filtering perform linear work", () {
      const n = 256;
      final list = _TrackedList(List.generate(n, (i) => i));
      final view = list.reversedView;
      final items = Iterable.generate(n, (i) => i);
      view.addAll(items);
      view.insertAll(n, items);
      view.replaceRange(n, n + 1, items);
      view.removeWhere((v) => v.isOdd);
      expect(list.reads + list.writes, lessThan(50 * n));
      final block = items.where((v) => v.isEven).toList();
      expect(view, [...block.reversed, ...block, ...block.skip(1), ...block]);
    });

    test("equal-length replacement touches only the selected range", () {
      final list = _TrackedList(List.filled(1000, 0, growable: true));
      list.reversedView.replaceRange(990, 992, [1, 2]);
      expect(list.writes, 2);
      expect(list.reads, 0);
    });

    for (final retain in [true, false]) {
      test("${retain ? 'retainWhere' : 'removeWhere'} compacts during traversal", () {
        final list = _TrackedList([1, 2, 3, 4]);
        final view = list.reversedView;
        bool predicate(int v) {
          if (v == 2) expect(list.writes, greaterThan(0));
          return retain ? v.isOdd : v.isEven;
        }

        if (retain) {
          view.retainWhere(predicate);
        } else {
          view.removeWhere(predicate);
        }
        expect(view, [3, 1]);
      });
    }

    test("filtering keeps the unvisited tail if a predicate throws", () {
      final view = [1, 2, 3, 4].reversedView;
      expect(
          () => view.removeWhere((v) {
                if (v == 2) throw StateError("Stop");
                return v == 4;
              }),
          throwsStateError);
      expect(view, [3, 2, 1]);
    });

    test("filtering detects concurrent length changes", () {
      final list = [1, 2, 3];
      expect(
          () => list.reversedView.retainWhere((v) {
                list.add(4);
                return true;
              }),
          throwsA(isA<ConcurrentModificationError>()));
    });

    test("fixed-length lists reject structural changes before overwriting", () {
      final list = List.of([1, 2, 3], growable: false);
      final view = list.reversedView;
      expect(() => view.removeWhere((v) => v == 3), throwsUnsupportedError);
      expect(() => view.retainWhere((v) => v == 1), throwsUnsupportedError);
      expect(() => view.replaceRange(0, 2, [7, 8]), throwsUnsupportedError);
      expect(() => view.insertAll(0, [4]), throwsUnsupportedError);
      expect(list, [1, 2, 3]);
    });
  });

  group("reversedView cast contract", () {
    test("contains and remove bypass casts and keep view order", () {
      final list = <Object>["a", 1, "a", 2];
      final List<Object> cast = list.reversedView.cast<int>();
      expect(cast.contains("a"), isTrue);
      expect(cast.contains("b"), isFalse);
      expect(cast.remove("a"), isTrue);
      expect(list, ["a", 1, 2]);
      expect(cast.remove("b"), isFalse);
      expect(() => cast.last, throwsA(isA<TypeError>()));
    });

    test("bulk insertions move existing elements without reading them as the cast type", () {
      final list = <Object>["a", 1, "b", 2];
      final cast = list.reversedView.cast<int>();
      cast.addAll([3, 4]);
      cast.insertAll(2, [5, 6]);
      cast.replaceRange(0, 1, [7, 8]);
      expect(list, [4, 3, "a", 1, 6, 5, "b", 8, 7]);
    });

    test("a wider cast still enforces the original type on writes", () {
      final list = [1, 2, 3];
      final cast = list.reversedView.cast<num>();
      expect(() => cast[1] = 1.5, throwsA(isA<TypeError>()));
      expect(() => cast.add(1.5), throwsA(isA<TypeError>()));
      expect(() => cast.insertAll(1, [4, 1.5]), throwsA(isA<TypeError>()));
      expect(list, [1, 2, 3]);
      cast[0] = 4;
      expect(list.last, 4);
    });

    test("same-type cast reuses the view and a second cast stays live", () {
      final list = <Object>[1, 2];
      final view = list.reversedView;
      expect(view.cast<Object>(), same(view));
      final ints = view.cast<int>();
      expect(ints.cast<int>(), same(ints));
      final again = ints.cast<Object>();
      again.add("x");
      expect(list, ["x", 1, 2]);
      expect(view.last, "x");
    });
  });

  group("reversedView lazy input and error handling", () {
    test("empty and invalid ranges do not start the input iterator", () {
      var started = false;
      Iterable<int> input() sync* {
        started = true;
        yield 42;
      }

      final view = [1, 2, 3].reversedView;
      for (final i in [0, 1, view.length]) {
        view.setRange(i, i, input(), 5);
      }
      expect(() => view.setRange(0, 1, input(), -1), throwsRangeError);
      expect(() => view.setRange(0, 4, input()), throwsRangeError);
      expect(() => view.setAll(-1, input()), throwsRangeError);
      expect(() => view.insertAll(4, input()), throwsRangeError);
      expect(() => view.replaceRange(2, 1, input()), throwsRangeError);
      expect(started, isFalse);
      expect(view, [3, 2, 1]);
    });

    test("failed replacement preserves completed writes and undoes surplus appends", () {
      final error = StateError("input failed");
      Iterable<int> input() sync* {
        yield 7;
        yield 8;
        yield 9;
        throw error;
      }

      final list = [1, 2, 3, 4];
      expect(() => list.reversedView.replaceRange(1, 2, input()), throwsA(same(error)));
      expect(list, [1, 2, 7, 4]);
    });

    test("lazy transformations run only on demand and can be iterated again", () {
      final list = [1, 2, 3, 4];
      final visited = <int>[];
      final result = list.reversedView.where((v) {
        visited.add(v);
        return v.isOdd;
      }).take(1);
      expect(visited, isEmpty);
      expect(result.toList(), [3]);
      expect(visited, [4, 3]);
      list.add(5);
      expect(result.toList(), [5]);
      expect(visited, [4, 3, 5]);
    });

    test("a lazy setAll cannot extend the destination", () {
      final list = [1, 2, 3];
      final values = [10, 20].where((_) => true);
      expect(() => list.reversedView.setAll(2, values), throwsRangeError);
      expect(list, [10, 2, 3]);
    });

    test("skipCount past the input fails before writing", () {
      final list = [1, 2, 3];
      for (final input in [list, list.reversedView, list.where((_) => true)]) {
        expect(() => list.reversedView.setRange(0, 1, input, 4), throwsStateError);
      }
      expect(list, [1, 2, 3]);
    });

    test("a new iterator sees edits and a running iterator sees element writes", () {
      final list = [1, 2, 3];
      final view = list.reversedView;
      final iterator = view.iterator;
      expect(iterator.moveNext(), isTrue);
      list[1] = 9;
      expect(iterator.moveNext(), isTrue);
      expect(iterator.current, 9);
      list.removeLast();
      expect(iterator.moveNext, throwsA(isA<ConcurrentModificationError>()));
      expect(view.toList(), [9, 1]);
    });
  });

  test("reversedView on typed data writes through with integer conversion", () {
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    final view = bytes.reversedView;
    view[0] = -1;
    view.setAll(1, [256, 257]);
    expect(bytes, [1, 1, 0, 255]);
    view.setRange(1, 4, view);
    expect(bytes, [1, 0, 255, 255]);
    expect(() => view.removeWhere((v) => v == 255), throwsUnsupportedError);
    expect(() => view.replaceRange(1, 2, [7]), throwsUnsupportedError);
    expect(bytes, [1, 0, 255, 255]);
  });

  group("reversedView combinations of edits", () {
    test("removeWhere and retainWhere cover every selection up to six elements", () {
      for (var size = 0; size <= 6; size++) {
        final values = List.generate(size, (i) => i);
        for (var mask = 0; mask < 1 << size; mask++) {
          bool selected(int i) => (mask & (1 << i)) != 0;
          final removed = values.reversed.toList().reversedView..removeWhere(selected);
          final retained = values.reversed.toList().reversedView..retainWhere(selected);
          final reason = "size $size, mask $mask";
          expect(removed, values.where((v) => !selected(v)), reason: reason);
          expect(retained, values.where(selected), reason: reason);
        }
      }
    });

    // Replay the same edits through a plain List and through nested live
    // views. Generate all arguments before applying an edit to either side.
    for (final depth in [1, 2, 3]) {
      test("mixed nullable edits with $depth reversal(s)", () {
        final random = Random(101);
        final backing = <int?>[1, null, 1, 3];
        var view = backing;
        for (var i = 0; i < depth; i++) {
          view = view.reversedView;
        }
        final model = depth.isOdd ? backing.reversed.toList() : backing.toList();
        final map = view.asMap();
        int? value() => random.nextBool() ? null : random.nextInt(5);

        for (var step = 0; step < 300; step++) {
          final n = model.length;
          final start = random.nextInt(n + 1);
          final end = start + random.nextInt(n - start + 1);
          final items = List.generate(random.nextInt(5), (_) => value());
          final skip = random.nextInt(n - (end - start) + 1);
          final item = value();
          final newLength = random.nextInt(16);
          final operation = random.nextInt(12);
          final reason = "step $step, operation $operation, range [$start, $end), input $items";

          Object? edit(List<int?> list) {
            switch (operation) {
              case 0:
                list.insertAll(start, items);
              case 1:
                list.replaceRange(start, end, items.where((_) => true));
              case 2:
                list.setRange(start, end, list, skip);
              case 3:
                list.fillRange(start, end, item);
              case 4:
                list.length = newLength;
              case 5:
                list.removeRange(start, end);
              case 6:
                list.removeWhere((v) => v == item);
              case 7:
                list.addAll(items);
              case 8:
                return list.remove(item);
              case 9:
                list.insert(start, item);
              case 10:
                if (start < n) return list.removeAt(start);
              case 11:
                list.setAll(start, items.take(n - start));
            }
            return null;
          }

          final result = edit(model);
          expect(edit(view), result, reason: reason);
          expect(view, model, reason: reason);
          expect(backing, depth.isOdd ? model.reversed : model, reason: reason);
          expect(map, model.asMap(), reason: reason);
        }
      });
    }
  });

  group("reversedView errors and boundaries", () {
    test("empty list", () {
      final view = <int>[].reversedView;
      expect(() => view.first = 1, throwsStateError);
      expect(() => view.last = 1, throwsStateError);
      expect(() => view.removeLast(), throwsRangeError);
      expect(() => view.firstWhere((_) => true), throwsStateError);
      expect(() => view.lastWhere((_) => true), throwsStateError);
      expect(() => view.singleWhere((_) => true), throwsStateError);
      expect(view.any((_) => true), isFalse);
      expect(view.every((_) => false), isTrue);
      expect(view.join(), "");
    });

    test("invalid lengths and indices leave the list unchanged", () {
      final view = [1, 2, 3].reversedView;
      expect(() => view.length = -1, throwsRangeError);
      expect(() => view.length = 4, throwsA(isA<TypeError>()));
      for (final i in [-1, 3]) {
        expect(() => view[i], throwsRangeError);
        expect(() => view.elementAt(i), throwsRangeError);
        expect(() => view.removeAt(i), throwsRangeError);
      }
      for (final i in [-1, 4]) {
        expect(() => view.insert(i, 10), throwsRangeError);
        expect(() => view.insertAll(i, [10]), throwsRangeError);
        expect(() => view.setAll(i, const Iterable<int>.empty()), throwsRangeError);
      }
      expect(view, [3, 2, 1]);
    });

    test("invalid ranges fail immediately, even without iteration", () {
      final view = [1, 2, 3].reversedView;
      for (final (start, end) in [(-1, 1), (2, 1), (0, 4)]) {
        expect(() {
          view.getRange(start, end);
        }, throwsRangeError);
        expect(() => view.sublist(start, end), throwsRangeError);
        expect(() => view.fillRange(start, end, 0), throwsRangeError);
        expect(() => view.removeRange(start, end), throwsRangeError);
        expect(() => view.replaceRange(start, end, [1]), throwsRangeError);
        expect(() => view.setRange(start, end, [1, 2, 3, 4]), throwsRangeError);
      }
      expect(view, [3, 2, 1]);
    });

    test("setRange handles short sources, skip counts and lazy inputs", () {
      final view = [1, 2, 3].reversedView;
      expect(() => view.setRange(0, 2, [1, 2], 1), throwsStateError);
      expect(() => view.setRange(0, 2, [1, 2], -1), throwsRangeError);
      expect(view, [3, 2, 1]);
      Iterable<int> items() sync* {
        yield 10;
        yield 11;
        yield 12;
        fail("Read past the requested range");
      }

      view.setRange(1, 3, items(), 1);
      expect(view, [3, 11, 12]);
    });

    test("fixed-length lists allow writes but reject resizing", () {
      final list = List<int?>.of([1, 2, 3], growable: false);
      final view = list.reversedView;
      view.fillRange(0, 2);
      view.last = 9;
      expect(() => view.add(4), throwsUnsupportedError);
      expect(() => view.removeAt(1), throwsUnsupportedError);
      expect(() => view.length = 1, throwsUnsupportedError);
      expect(list, [9, null, null]);
    });

    test("unmodifiable lists reject edits", () {
      final view = List<int>.unmodifiable([1, 2, 3]).reversedView;
      expect(() => view[0] = 4, throwsUnsupportedError);
      expect(() => view.setAll(0, [4]), throwsUnsupportedError);
      expect(() => view.remove(1), throwsUnsupportedError);
      expect(() => view.clear(), throwsUnsupportedError);
      expect(view, [3, 2, 1]);
    });

    test("iterator detects changes in length", () {
      final list = [1, 2, 3];
      final iterator = list.reversedView.iterator;
      expect(iterator.moveNext(), isTrue);
      list.add(4);
      expect(iterator.moveNext, throwsA(isA<ConcurrentModificationError>()));
    });
  });
}

// Count indexed work instead of relying on timing-sensitive benchmarks.
class _TrackedList extends ListBase<int> {
  final List<int> _items;
  int reads = 0;
  int writes = 0;
  int additions = 0;

  _TrackedList(this._items);

  @override
  int get length => _items.length;

  @override
  set length(int value) => _items.length = value;

  @override
  int operator [](int index) {
    reads++;
    return _items[index];
  }

  @override
  void operator []=(int index, int value) {
    writes++;
    _items[index] = value;
  }

  @override
  void add(int value) {
    additions++;
    writes++;
    _items.add(value);
  }

  @override
  List<int> toList({bool growable = true}) => fail("Unexpected list copy");

  @override
  Iterable<int> get reversed => fail("Unexpected reversed wrapper");
}
