// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:math";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

void main() {
  test("empty maps reject insertions without calling either callback", () {
    final map = ListMap<String?, int?>.empty();
    map.addAll({});
    map.addEntries([]);
    map.addEntries(map.entries);
    map.updateAll((_, __) => fail("Unexpected update"));
    expect(() => map.update(null, (_) => fail("update"), ifAbsent: () => fail("ifAbsent")),
        throwsUnsupportedError);
    expect(() => map.addAll({null: null}), throwsUnsupportedError);
    expect(() => map.addEntries([const MapEntry(null, null)]), throwsUnsupportedError);
    expect(map, isEmpty);
  });

  test("update distinguishes null values, null keys and missing keys", () {
    final map = ListMap<String?, int?>.of({null: null, "x": 2});
    var calls = 0;
    expect(
        map.update(null, (old) {
          calls++;
          expect(old, isNull);
          return 3;
        }, ifAbsent: () => fail("ifAbsent")),
        3);
    expect(map.update("x", (old) => null), isNull);
    expect(map.containsKey("x"), isTrue);
    expect(() => map.update("y", (_) => fail("update")), throwsUnsupportedError);
    expect(() => map.update("y", (_) => fail("update"), ifAbsent: () => fail("ifAbsent")),
        throwsUnsupportedError);
    expect(calls, 1);
    expect(map, {null: 3, "x": null});
  });

  test("update and updateAll preserve callback errors and completed writes", () {
    final error = StateError("callback");
    final map = ListMap.of({"b": 1, "a": 2, "c": 3});
    expect(() => map.update("b", (_) => throw error), throwsA(same(error)));
    expect(map["b"], 1);
    final seen = <String>[];
    expect(
        () => map.updateAll((k, v) {
              seen.add(k);
              if (k == "a") throw error;
              return v + 10;
            }),
        throwsA(same(error)));
    expect(seen, ["b", "a"]);
    expect(map, {"b": 11, "a": 2, "c": 3});
    map.updateAll((k, v) => v + 1);
    expect(map.values, [12, 3, 4]);
  });

  test("updateAll reads changes to later values in the current order", () {
    final map = ListMap.of({"b": 2, "a": 1, "c": 3})..sort();
    map.updateAll((k, v) {
      if (k == "a") map.update("c", (old) => old + 4);
      return v * 2;
    });
    expect(map.values, [2, 4, 14]);
  });

  for (var size = 1; size <= 10; size++) {
    test("all updates match a native map and preserve order for size $size", () {
      final map = ListMap<int, int?>.fromIterables(
          List.generate(size, (i) => i), List.generate(size, (i) => i.isEven ? null : i));
      final keys = map.keys;
      final values = map.values;
      final entries = map.entries;
      for (var seed = 0; seed < 5; seed++) {
        if (seed == 0) {
          map.sort((a, b) => b.compareTo(a));
        } else {
          map.shuffle(Random(seed));
        }
        final reference = Map<int, int?>.fromEntries(entries);
        void check() {
          expect(keys, reference.keys);
          expect(values, reference.values);
          expect(entries.map((e) => e.key), reference.keys);
          expect(entries.map((e) => e.value), reference.values);
          expect(map.length, size);
          for (var i = 0; i < size; i++) {
            expect(map.keyAt(i), reference.keys.elementAt(i));
            expect(map.valueAt(i), reference[map.keyAt(i)]);
            expect(map.entryAt(i).value, reference[map.keyAt(i)]);
          }
        }

        final seen = <int>[];
        int? change(int key, int? old) => old == null ? key : old + 2;
        map.updateAll((key, old) {
          seen.add(key);
          return change(key, old);
        });
        reference.updateAll(change);
        expect(seen, reference.keys);
        check();
        final updates = {for (final k in keys.where((k) => k.isEven)) k: -k};
        map.addAll(updates);
        reference.addAll(updates);
        check();
        final replacements = [
          for (final k in keys) ...[MapEntry(k, k), MapEntry<int, int?>(k, null)]
        ];
        map.addEntries(replacements);
        reference.addEntries(replacements);
        check();
        map.addAll(map);
        map.addEntries(entries);
        check();
      }
    });
  }

  for (final mode in ["addAll", "addEntries", "lazy"]) {
    test("$mode checks every key before writing", () {
      for (var index = 0; index < 4; index++) {
        final map = ListMap.of({1: 1, 2: 2, 3: 3});
        final keys = [1, 2, 3]..insert(index, 4);
        final changes = {for (final k in keys) k: -k};
        expect(() {
          if (mode == "addAll") {
            map.addAll(changes);
          } else {
            map.addEntries(mode == "lazy" ? changes.entries : changes.entries.toList());
          }
        }, throwsUnsupportedError);
        expect(map, {1: 1, 2: 2, 3: 3});
        expect(map.keys, [1, 2, 3]);
      }
    });
  }

  test("addEntries consumes a lazy alias once and keeps the last entry", () {
    final map = ListMap<String?, int?>.of({"a": 1, null: 2});
    var iterations = 0;
    Iterable<MapEntry<String?, int?>> entries() sync* {
      iterations++;
      yield const MapEntry("a", null);
      yield MapEntry(null, map["a"]);
      yield const MapEntry("a", 3);
    }

    map.addEntries(entries());
    expect(iterations, 1);
    expect(map, {"a": 3, null: 1});
    map.addAll({null: null, "a": null});
    map.updateAll((key, value) => key == null ? 0 : value);
    expect(map, {"a": null, null: 0});
  });

  test("addEntries stops at an invalid key and propagates iteration errors", () {
    final map = ListMap.of({1: 2});
    final error = StateError("iteration");
    Iterable<MapEntry<int, int>> entries(bool invalid) sync* {
      yield const MapEntry(1, 3);
      if (invalid) yield const MapEntry(2, 4);
      throw error;
    }

    expect(() => map.addEntries(entries(true)), throwsUnsupportedError);
    expect(() => map.addEntries(entries(false)), throwsA(same(error)));
    expect(map, {1: 2});
    final source = {1: 3, 2: 4};
    expect(
        () => map.addEntries(source.entries.map((entry) {
              source.clear();
              return entry;
            })),
        throwsConcurrentModificationError);
    expect(map, {1: 2});
  });

  test("unsafeFrom honors its key order and the backing map's identity equality", () {
    final a = _Key(1);
    final b = _Key(1);
    final source = Map<_Key, int>.identity()
      ..[a] = 1
      ..[b] = 2;
    final map = ListMap.unsafeFrom(map: source, list: [b, a]);
    final order = <_Key>[];
    map.updateAll((k, v) {
      order.add(k);
      return v + 2;
    });
    expect(order.first, same(b));
    expect(order.last, same(a));
    map.addAll({a: 5});
    map.addEntries([MapEntry(b, 6)]);
    expect(map.update(b, (old) => old * 2), 12);
    expect(source[a], 5);
    expect(source[b], 12);
    expect(() => map.addAll({_Key(1): 9}), throwsUnsupportedError);
    expect(map.length, 2);
  });

  test("casts share valid writes and reject incompatible keys and values", () {
    final map = ListMap.of({"a": 1, "b": 2});
    final cast = map.cast<Object, num>();
    cast.addAll({"a": 3});
    cast.addEntries([const MapEntry("b", 4)]);
    expect(cast.update("a", (v) => v + 1), 4);
    cast.updateAll((key, value) => value * 2);
    expect(map.values, [8, 8]);
    expect(() => cast.addAll({1: 0}), throwsUnsupportedError);
    expect(() => cast.addEntries([const MapEntry("a", 1.5)]), throwsA(isA<TypeError>()));
    expect(() => cast.addAll({"a": 1.5}), throwsA(isA<TypeError>()));
    expect(() => cast.update("a", (_) => 1.5), throwsA(isA<TypeError>()));
    expect(() => cast.updateAll((_, __) => 1.5), throwsA(isA<TypeError>()));
    expect(map.values, [8, 8]);
    cast.cast<String, int>().updateAll((k, v) => v + 1);
    expect(map.values, [9, 9]);
  });

  test("large maps use key lookups for point updates and linear work for batches", () {
    var comparisons = 0;
    void compare() => comparisons++;
    const size = 5000;
    final keys = List.generate(size, (i) => _Key(i, onCompare: compare));
    final map = ListMap.of({for (final key in keys) key: 0});
    final changes = {for (final key in keys.reversed) _Key(key.id, onCompare: compare): key.id};
    comparisons = 0;
    map.update(_Key(size - 1, onCompare: compare), (v) => v + 1);
    expect(comparisons, lessThan(20));
    expect(map.valueAt(size - 1), 1);
    map.addAll(changes);
    expect(map.valueAt(1234), 1234);
    map.addEntries(changes.entries.map((e) => MapEntry(e.key, -e.value)));
    var calls = 0;
    map.updateAll((k, v) {
      calls++;
      return v + 1;
    });
    expect(comparisons, lessThan(size * 30));
    expect(calls, size);
    expect(map.valueAt(size - 1), 2 - size);
    expect(map.keyAt(size - 1), same(keys.last));
  });

  test("invalid writes from an update callback leave the key order intact", () {
    final map = ListMap.of({1: 1, 2: 2});
    expect(() => map.update(1, (v) => map[3] = v), throwsUnsupportedError);
    expect(
        () => map.updateAll((key, v) {
              if (key == 2) map.addAll({1: 3, 3: 4});
              return -v;
            }),
        throwsUnsupportedError);
    expect(map.keys, [1, 2]);
    expect(map.values, [-1, 2]);
  });

  test("a read-only backing map cannot be written through unsafe", () {
    final map = ListMap.unsafe(Map<int, int>.unmodifiable({1: 2}));
    expect(() => map.addAll({1: 3}), throwsUnsupportedError);
    expect(() => map.addEntries([const MapEntry(1, 3)]), throwsUnsupportedError);
    expect(() => map.update(1, (v) => v + 1), throwsUnsupportedError);
    expect(() => map.updateAll((k, v) => v + 1), throwsUnsupportedError);
    expect(map, {1: 2});
  });

  test("narrow casts check reads lazily and can overwrite an incompatible value", () {
    final map = ListMap<String, Object?>.of({"a": 1, "b": "x"});
    final cast = map.cast<String, int>();
    expect(cast.update("a", (v) => v + 1), 2);
    expect(() => cast.update("b", (_) => fail("update")), throwsA(isA<TypeError>()));
    expect(() => cast.updateAll((_, v) => v + 1), throwsA(isA<TypeError>()));
    cast.addAll({"b": 4});
    expect(map.values, [3, 4]);
  });
}

class _Key {
  final int id;
  final void Function()? onCompare;
  _Key(this.id, {this.onCompare});

  @override
  int get hashCode => id;

  @override
  bool operator ==(Object other) {
    onCompare?.call();
    return other is _Key && other.id == id;
  }
}
