// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections
// ignore_for_file: prefer_const_constructors, prefer_final_locals, prefer_final_in_for_each
import "dart:collection";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

import "map_view_checks.dart";

void main() {
  checkMapReads(UnmodifiableMapFromIMap<String?, int?>.new);
  checkMapReads((source) => UnmodifiableMapFromIMap.fromMap(source.unlock));

  test("all writes reject empty inputs, present keys and callbacks", () {
    for (final source in [
      <String, int>{},
      {"a": 1}
    ]) {
      final view = UnmodifiableMapFromIMap(source.lock);
      for (final map in [view, view.cast<String, num>()]) {
        expect(() => map.addAll(<String, int>{}), throwsUnsupportedError);
        expect(() => map.addEntries(<MapEntry<String, int>>[]), throwsUnsupportedError);
        expect(() => map.putIfAbsent("a", () => fail("Called ifAbsent")), throwsUnsupportedError);
        expect(() => map.update("a", (_) => fail("Called update")), throwsUnsupportedError);
        expect(() => map.updateAll((k, v) => fail("Called update")), throwsUnsupportedError);
        expect(() => map.removeWhere((k, v) => fail("Called predicate")), throwsUnsupportedError);
      }
    }
  });

  test("keys, values, entries and casts follow the source, lock takes a snapshot", () {
    final source = <Object?, Object?>{"a": 1, "b": "x"};
    final view = UnmodifiableMapFromIMap.fromMap(source);
    final snapshot = view.lock;
    final cast = view.cast<String, int>();
    final keys = cast.keys;
    final values = cast.values;
    final entries = cast.entries;
    expect(() => cast["b"], throwsA(isA<TypeError>()));
    final it = keys.iterator..moveNext();
    source
      ..["b"] = 2
      ..["c"] = 3;
    expect(it.moveNext, throwsConcurrentModificationError);
    expect(keys, ["a", "b", "c"]);
    expect(values, [1, 2, 3]);
    expect(entries.map((e) => e.value), values);
    expect(snapshot["b"], "x");
    expect(UnmodifiableMapFromIMap(snapshot).lock, same(snapshot));
  });

  test("native map lookup and iteration require no key scan", () {
    final source = _NoKeysMap();
    final view = UnmodifiableMapFromIMap.fromMap(source);
    expect(view.containsKey(1), isTrue);
    expect(view.values, [2]);
    expect(view.entries.single.value, 2);
    expect(view.map((k, v) => MapEntry(v, k)), {2: 1});
    expect(view.length, 1);
  });
  //
  test("Empty Initialization", () {
    expect(UnmodifiableMapFromIMap({}.lock).isEmpty, isTrue);
  });

  test("[]", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final UnmodifiableMapFromIMap<String, int> unmodifiableMapView =
            UnmodifiableMapFromIMap(baseMap.lock),
        unmodifiableMapViewFromMap = UnmodifiableMapFromIMap.fromMap(baseMap);
    final List<UnmodifiableMapFromIMap<String, int>> views = [
      unmodifiableMapView,
      unmodifiableMapViewFromMap,
    ];

    views.forEach((UnmodifiableMapFromIMap<String, int> view) {
      expect(view["a"], 1);
      expect(view["b"], 2);
      expect(view["c"], 3);
      expect(view["d"], isNull);
    });
  });

  test("keys", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final UnmodifiableMapFromIMap<String, int> unmodifiableMapView =
            UnmodifiableMapFromIMap(baseMap.lock),
        unmodifiableMapViewFromMap = UnmodifiableMapFromIMap.fromMap(baseMap);
    final List<UnmodifiableMapFromIMap<String, int>> views = [
      unmodifiableMapView,
      unmodifiableMapViewFromMap,
    ];

    views.forEach((UnmodifiableMapFromIMap<String, int> view) {
      baseMap.keys.forEach((String key) => expect(view.keys.contains(key), isTrue));
      expect(baseMap.keys.length, view.keys.length);
    });
  });

  test("lock", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final UnmodifiableMapFromIMap<String, int> unmodifiableMapView =
            UnmodifiableMapFromIMap(baseMap.lock),
        unmodifiableMapViewFromMap = UnmodifiableMapFromIMap.fromMap(baseMap);
    final List<UnmodifiableMapFromIMap<String, int>> views = [
      unmodifiableMapView,
      unmodifiableMapViewFromMap,
    ];

    views.forEach((UnmodifiableMapFromIMap<String, int> view) => expect(view.lock, baseMap.lock));
  });

  test("[]=", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final UnmodifiableMapFromIMap<String, int> unmodifiableMapView =
            UnmodifiableMapFromIMap(baseMap.lock),
        unmodifiableMapViewFromMap = UnmodifiableMapFromIMap.fromMap(baseMap);
    final List<UnmodifiableMapFromIMap<String, int>> views = [
      unmodifiableMapView,
      unmodifiableMapViewFromMap,
    ];

    views.forEach((UnmodifiableMapFromIMap<String, int> view) =>
        expect(() => view["a"] = 10, throwsUnsupportedError));
  });

  test("clear", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final UnmodifiableMapFromIMap<String, int> unmodifiableMapView =
            UnmodifiableMapFromIMap(baseMap.lock),
        unmodifiableMapViewFromMap = UnmodifiableMapFromIMap.fromMap(baseMap);
    final List<UnmodifiableMapFromIMap<String, int>> views = [
      unmodifiableMapView,
      unmodifiableMapViewFromMap,
    ];

    views.forEach((UnmodifiableMapFromIMap<String, int> view) =>
        expect(() => view.clear(), throwsUnsupportedError));
  });

  test("remove", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final UnmodifiableMapFromIMap<String, int> unmodifiableMapView =
            UnmodifiableMapFromIMap(baseMap.lock),
        unmodifiableMapViewFromMap = UnmodifiableMapFromIMap.fromMap(baseMap);
    final List<UnmodifiableMapFromIMap<String, int>> views = [
      unmodifiableMapView,
      unmodifiableMapViewFromMap,
    ];

    views.forEach((UnmodifiableMapFromIMap<String, int> view) =>
        expect(() => view.remove("a"), throwsUnsupportedError));
  });
}

class _NoKeysMap extends MapView<int, int> {
  _NoKeysMap() : super({1: 2});

  @override
  Iterable<int> get keys => throw StateError("Unexpected key scan");
}
