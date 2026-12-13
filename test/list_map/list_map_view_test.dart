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
  test("cast is lazy, read-only and keeps keys, values and entries live", () {
    final source = <Object?, Object?>{"a": 1, 2: "x"};
    final view = ListMapView(source);
    expect(view.cast<Object?, Object?>(), same(view));
    final cast = view.cast<String, int>();
    final keys = cast.keys;
    final values = cast.values;
    final entries = cast.entries;
    expect(cast["a"], 1);
    expect(() => keys.last, throwsA(isA<TypeError>()));
    expect(() => values.last, throwsA(isA<TypeError>()));
    expect(() => cast["a"] = 2, throwsUnsupportedError);
    expect(() => cast.insert(0, "b", 2), throwsUnsupportedError);
    expect(() => cast.sort(), throwsUnsupportedError);
    expect(cast.cast<Object?, Object?>()[2], "x");
    source
      ..remove(2)
      ..["b"] = 3;
    expect(keys, ["a", "b"]);
    expect(values, [1, 3]);
    expect(entries.map((e) => e.key), keys);
    expect(cast.entryAt(1).value, 3);
    final it = entries.iterator..moveNext();
    source.clear();
    expect(it.moveNext, throwsConcurrentModificationError);
    expect(cast, isEmpty);
  });

  test("present nulls, absent keys, iteration order and independent map result", () {
    final source = <String?, int?>{null: 1, "a": null, "b": 1};
    final view = ListMapView(source);
    expect(view.containsKey(null), isTrue);
    expect(view.containsValue(null), isTrue);
    expect(view.getOrThrow("a"), isNull);
    expect(view.entry("a").value, isNull);
    expect(view.entryOrNull("a")!.key, "a");
    expect(view.entryOrNullValue("missing").value, isNull);
    expect(view[null], 1);
    final keys = source.keys.toList();
    for (final key in [...keys, "missing"]) {
      for (var start = -1; start <= keys.length; start++) {
        expect(view.indexOfKey(key, start), keys.indexOf(key, start));
      }
    }
    final result = view.map((k, v) => MapEntry(v, k));
    source.clear();
    expect(result, {1: "b", null: "a"});
    expect(view.keys, isEmpty);
  });

  test("cast reads no keys and non-null lookups use a single probe", () {
    final source = _TrackedMap();
    final view = ListMapView(source);
    expect(view.cast<int, num>()[1], 2);
    expect(view.getOrThrow(1), 2);
    expect(view.entry(1).value, 2);
    expect(view.entryOrNull(1)!.value, 2);
    expect(source.reads, 4);
  });

  test("ordering", () {
    // 1) Regular usage
    ListMapView<String, int> listMapView =
        ListMapView({"a": 1, "c": 3, "b": 2, "d": 4, "e": 5, "f": 6});

    expect(listMapView.entryAt(0).key, "a");
    expect(listMapView.entryAt(0).value, 1);
    expect(listMapView.entryAt(2).key, "b");
    expect(listMapView.entryAt(2).value, 2);
    expect(listMapView.entryAt(1).key, "c");
    expect(listMapView.entryAt(1).value, 3);
    expect(listMapView.entryAt(3).key, "d");
    expect(listMapView.entryAt(3).value, 4);
    expect(listMapView.entryAt(4).key, "e");
    expect(listMapView.entryAt(4).value, 5);
    expect(listMapView.entryAt(5).key, "f");
    expect(listMapView.entryAt(5).value, 6);

    // 2) Empty
    listMapView = ListMapView({});
    expect(listMapView, {});
    expect(listMapView.length, 0);
  });

  test("[]=", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view["a"] = 2, throwsUnsupportedError);
  });

  test("addAll", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.addAll({"a": 3, "d": 10}), throwsUnsupportedError);
  });

  test("addEntries", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.addEntries([MapEntry("a", 3), MapEntry("d", 10)]), throwsUnsupportedError);
  });

  test("clear", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.clear(), throwsUnsupportedError);
  });

  test("containsValue", () {
    final ListMapView<String, int> listMapView = ListMapView({"a": 1, "b": 2, "c": 3});
    expect(listMapView.containsValue(1), isTrue);
    expect(listMapView.containsValue(100), isFalse);
  });

  test("entry", () {
    final ListMapView<String, int> listMapView = ListMapView({"a": 1, "b": 2, "c": 3});

    expect(listMapView.entry("a").key, "a");
    expect(listMapView.entry("a").value, 1);

    expect(() => listMapView.entry("z").key, throwsStateError);
    expect(() => listMapView.entry("z").value, throwsStateError);
  });

  test("entryOrNull", () {
    final ListMapView<String, int> listMapView = ListMapView({"a": 1, "b": 2, "c": 3});

    expect(listMapView.entryOrNull("a")?.key, "a");
    expect(listMapView.entryOrNull("a")?.value, 1);

    expect(listMapView.entryOrNull("z"), isNull);
  });

  test("entryOrNullValue", () {
    final ListMapView<String, int> listMapView = ListMapView({"a": 1, "b": 2, "c": 3});

    expect(listMapView.entryOrNullValue("a").key, "a");
    expect(listMapView.entryOrNullValue("a").value, 1);

    expect(listMapView.entryOrNullValue("z").key, "z");
    expect(listMapView.entryOrNullValue("z").value, isNull);
  });

  test("forEach", () {
    final ListMapView<String, int> listMapView =
        ListMapView({"a": 1, "b": 2, "c": 3, "d": 4, "e": 5, "f": 6});
    int result = 100;
    listMapView.forEach((String k, int v) => result *= 1 + v);
    expect(result, 504000);
  });

  test("putIfAbsent", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.putIfAbsent("a", () => 10), throwsUnsupportedError);
  });

  test("isEmpty | isNotEmpty", () {
    expect(ListMapView({}).isEmpty, isTrue);
    expect(ListMapView<String, int>({}).isEmpty, isTrue);
    expect(ListMapView({"a": 1}).isEmpty, isFalse);

    expect(ListMapView({}).isNotEmpty, isFalse);
    expect(ListMapView<String, int>({}).isNotEmpty, isFalse);
    expect(ListMapView({"a": 1}).isNotEmpty, isTrue);
  });

  test("map", () {
    final ListMap<String, int> listMapView =
        ListMapView({"a": 1, "b": 2, "c": 3, "d": 4, "e": 5, "f": 6});
    final Map<String, int> mapped =
        listMapView.map<String, int>((String k, int? v) => MapEntry(k, v! + 1));
    expect(mapped, {"a": 2, "b": 3, "c": 4, "d": 5, "e": 6, "f": 7});
  });

  test("remove", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.remove("a"), throwsUnsupportedError);
  });

  test("removeWhere", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.removeWhere((String key, int value) => key == "a"), throwsUnsupportedError);
  });

  test("update", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.update("a", (_) => fail("Unexpected update")), throwsUnsupportedError);
  });

  test("updateAll", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.updateAll((_, __) => fail("Unexpected update")), throwsUnsupportedError);
  });

  test("shuffle", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.shuffle(Random(0)), throwsUnsupportedError);
  });

  test("entryAt", () {
    final ListMapView<String, int> listMapView =
        ListMapView({"a": 1, "c": 3, "b": 2, "d": 4, "e": 5, "f": 6});

    expect(listMapView.entryAt(0).key, "a");
    expect(listMapView.entryAt(0).value, 1);
    expect(listMapView.entryAt(2).key, "b");
    expect(listMapView.entryAt(2).value, 2);
    expect(listMapView.entryAt(1).key, "c");
    expect(listMapView.entryAt(1).value, 3);
    expect(listMapView.entryAt(3).key, "d");
    expect(listMapView.entryAt(3).value, 4);
    expect(listMapView.entryAt(4).key, "e");
    expect(listMapView.entryAt(4).value, 5);
    expect(listMapView.entryAt(5).key, "f");
    expect(listMapView.entryAt(5).value, 6);

    expect(() => listMapView.entryAt(6), throwsRangeError);
    expect(() => listMapView.entryAt(-1), throwsRangeError);
  });

  test("keyAt", () {
    final ListMapView<String, int> listMapView =
        ListMapView({"a": 1, "c": 3, "b": 2, "d": 4, "e": 5, "f": 6});

    expect(listMapView.keyAt(0), "a");
    expect(listMapView.keyAt(2), "b");
    expect(listMapView.keyAt(1), "c");
    expect(listMapView.keyAt(3), "d");
    expect(listMapView.keyAt(4), "e");
    expect(listMapView.keyAt(5), "f");

    expect(() => listMapView.keyAt(6), throwsRangeError);
    expect(() => listMapView.keyAt(-1), throwsRangeError);
  });

  test("valueAt", () {
    final ListMapView<String, int> listMapView =
        ListMapView({"a": 1, "c": 3, "b": 2, "d": 4, "e": 5, "f": 6});

    expect(listMapView.valueAt(0), 1);
    expect(listMapView.valueAt(2), 2);
    expect(listMapView.valueAt(1), 3);
    expect(listMapView.valueAt(3), 4);
    expect(listMapView.valueAt(4), 5);
    expect(listMapView.valueAt(5), 6);

    expect(() => listMapView.valueAt(6), throwsRangeError);
    expect(() => listMapView.valueAt(-1), throwsRangeError);
  });

  test("sort", () {
    final ListMapView<String, int> view = ListMapView({"b": 1, "a": 2, "c": 10});
    expect(() => view.sort(), throwsUnsupportedError);
  });

  test("get", () {
    final ListMapView<String, int> view = ListMapView({"a": 1, "b": 2, "c": 3});
    expect(view.get("a"), 1);
    expect(view.get("z"), isNull);
  });

  test("getOrThrow", () {
    final ListMapView<String, int> view = ListMapView({"a": 1, "b": 2, "c": 3});
    expect(view.getOrThrow("a"), 1);
    expect(() => view.getOrThrow("z"), throwsStateError);
  });

  test("cast", () {
    final ListMapView<String, int> view = ListMapView({"a": 1, "b": 2, "c": 3});
    expect(view.cast<String, num>(), isA<ListMap<String, num>>());
  });

  test("indexOfKey", () {
    //
    // Map is NOT a ListMap:
    ListMapView<String, int> listMapView =
        ListMapView({"a": 1, "c": 3, "b": 2, "d": 4, "e": 5, "f": 6});

    expect(listMapView.indexOfKey("a"), 0);
    expect(listMapView.indexOfKey("b"), 2);
    expect(listMapView.indexOfKey("c"), 1);
    expect(listMapView.indexOfKey("d"), 3);
    expect(listMapView.indexOfKey("e"), 4);
    expect(listMapView.indexOfKey("f"), 5);
    expect(listMapView.indexOfKey("g"), -1);
    expect(listMapView.indexOfKey(""), -1);

    // 2) Empty
    listMapView = ListMapView({});
    expect(listMapView.indexOfKey(""), -1);
    expect(listMapView.indexOfKey("a"), -1);

    // --------------

    // Map is a ListMap:
    listMapView = ListMapView(ListMap.of({"a": 1, "c": 3, "b": 2, "d": 4, "e": 5, "f": 6}));

    expect(listMapView.indexOfKey("a"), 0);
    expect(listMapView.indexOfKey("b"), 2);
    expect(listMapView.indexOfKey("c"), 1);
    expect(listMapView.indexOfKey("d"), 3);
    expect(listMapView.indexOfKey("e"), 4);
    expect(listMapView.indexOfKey("f"), 5);
    expect(listMapView.indexOfKey("g"), -1);
    expect(listMapView.indexOfKey(""), -1);

    // 2) Empty
    listMapView = ListMapView({});
    expect(listMapView.indexOfKey(""), -1);
    expect(listMapView.indexOfKey("a"), -1);
  });
}

class _TrackedMap extends MapView<int, int> {
  _TrackedMap() : super({1: 2});
  int reads = 0;

  @override
  Iterable<int> get keys => throw StateError("Unexpected traversal");

  @override
  bool containsKey(Object? key) => throw StateError("Unexpected second probe");

  @override
  int? operator [](Object? key) {
    reads++;
    return super[key];
  }

  @override
  Map<RK, RV> cast<RK, RV>() => Map.castFrom<int, int, RK, RV>(this);
}
