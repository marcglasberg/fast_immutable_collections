// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections
// ignore_for_file: prefer_const_constructors, prefer_final_locals, prefer_final_in_for_each
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

import "map_view_checks.dart";

void main() {
  checkMapReads(ModifiableMapFromIMap<String?, int?>.new);
  checkMapReads((source) => ModifiableMapFromIMap<String?, int?>(null)..addAll(source.unlock));

  test("keys, values, entries and casts stay live across writes and clear", () {
    final source = {"a": 1, "b": 2}.lock;
    final view = ModifiableMapFromIMap(source);
    final keys = view.keys;
    final values = view.values;
    final entries = view.entries;
    expect(keys.length, 2);
    final cast = view.cast<Object?, num>();
    final it = values.iterator..moveNext();
    final pairs = entries.iterator..moveNext();
    expect(it.current, 1);
    expect(view.lock, same(source));
    cast["b"] = 3;
    expect(it.moveNext(), isTrue);
    expect(it.current, 3);
    expect(pairs.moveNext(), isTrue);
    expect(pairs.current.value, 3);
    expect(() => cast["a"] = 1.5, throwsA(isA<TypeError>()));
    expect(() => cast[2] = 3, throwsA(isA<TypeError>()));
    final after = view.keys;
    final snapshot = view.lock;
    view
      ..clear()
      ..["c"] = 4;
    expect(keys, ["c"]);
    expect(keys.length, 1);
    expect(after, ["c"]);
    expect(values, [4]);
    expect(entries.single.key, "c");
    expect(cast, {"c": 4});
    expect(snapshot, {"a": 1, "b": 3}.lock);
    expect(source["b"], 2);
  });

  test("absent removals, failed updates and existing null do not detach", () {
    final source = <String?, int?>{null: null, "x": 2}.lock;
    final view = ModifiableMapFromIMap(source);
    final Map<Object?, Object?> wide = view;
    expect(wide[1], isNull);
    expect(wide.remove(1), isNull);
    expect(view.remove("y"), isNull);
    expect(view.putIfAbsent(null, () => fail("present")), isNull);
    expect(() => view.update("y", (x) => x), throwsArgumentError);
    expect(() => view.update("x", (x) => throw StateError("failed")), throwsStateError);
    view
      ..addEntries([])
      ..addAll({})
      ..removeWhere((k, v) => false);
    expect(view.lock, same(source));
    expect(view.remove(null), isNull);
    expect(view.containsKey(null), isFalse);
    expect(wide[1], isNull);
    expect(wide.remove(1), isNull);
    expect(source.containsKey(null), isTrue);
  });

  test("combined edits agree with a native map, including nulls and duplicate keys", () {
    final original = <String?, int?>{null: 1, "a": null, "b": 3};
    final view = ModifiableMapFromIMap(original.lock);
    final native = {...original};
    void edit(void Function(Map<String?, int?>) change) {
      change(native);
      change(view);
      expect(view, native);
      expect(view.keys, native.keys);
      expect(view.values, native.values);
    }

    edit((m) => m.updateAll((k, v) => (v ?? 0) + 1));
    edit((m) => m.addAll({"c": 4, "a": 5}));
    edit((m) => m.addEntries([MapEntry(null, 2), MapEntry(null, null)]));
    edit((m) => m.update("d", (x) => x, ifAbsent: () => 9));
    edit((m) => m.update("d", (x) => x! + 1));
    edit((m) => m.putIfAbsent("e", () => 11));
    edit((m) => m.removeWhere((k, v) => v == null || v.isEven));
    edit((m) => m.remove("absent"));
    edit((m) => m.clear());
    edit((m) => m.clear());
  });

  test("concurrent structural edits invalidate all three iterators", () {
    for (final clear in [false, true]) {
      final view = ModifiableMapFromIMap({"a": 1, "b": 2}.lock);
      final keys = view.keys.iterator..moveNext();
      final values = view.values.iterator..moveNext();
      final entries = view.entries.iterator..moveNext();
      if (clear) {
        view.clear();
      } else {
        view
          ..remove("a")
          ..["c"] = 3;
      }
      expect(keys.moveNext, throwsConcurrentModificationError);
      expect(values.moveNext, throwsConcurrentModificationError);
      expect(entries.moveNext, throwsConcurrentModificationError);
    }
    final view = ModifiableMapFromIMap({"a": 1, "b": 2}.lock);
    expect(() => view.forEach((k, v) => view["c"] = 3), throwsConcurrentModificationError);
    final other = ModifiableMapFromIMap({"a": 1, "b": 2}.lock);
    expect(
        () => other.removeWhere((k, v) => other.remove(k) == v), throwsConcurrentModificationError);
  });

  test("filter sees value edits during the first traversal", () {
    final view = ModifiableMapFromIMap({"a": 1, "b": 2, "c": 3}.lock);
    final seen = <int>[];
    view.removeWhere((k, v) {
      seen.add(v);
      if (k == "a") view["b"] = 8;
      return v.isEven;
    });
    expect(seen, [1, 8, 3]);
    expect(view, {"a": 1, "c": 3});
  });
  //
  test("Empty Initialization", () {
    expect(ModifiableMapFromIMap({}.lock).isEmpty, isTrue);
    expect(ModifiableMapFromIMap(null).isEmpty, isTrue);
  });

  test("[]", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final IMap<String, int> imap = baseMap.lock;
    final ModifiableMapFromIMap<String, int> modifiableMapView = ModifiableMapFromIMap(imap);
    expect(modifiableMapView["a"], 1);
    expect(modifiableMapView["b"], 2);
    expect(modifiableMapView["c"], 3);
    expect(modifiableMapView["d"], isNull);
  });

  test("lock", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final IMap<String, int> imap = baseMap.lock;
    final ModifiableMapFromIMap<String, int> modifiableMapView = ModifiableMapFromIMap(imap);
    modifiableMapView.lock.forEach((String? key, int? value) => expect(baseMap[key!], value));
  });

  test("keys", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final IMap<String, int> imap = baseMap.lock;
    final ModifiableMapFromIMap<String, int> modifiableMapView = ModifiableMapFromIMap(imap);
    modifiableMapView.keys.forEach((String? key) => expect(baseMap.containsKey(key), isTrue));
  });

  test("[]=", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final IMap<String, int> imap = baseMap.lock;
    final ModifiableMapFromIMap<String, int> modifiableMapView = ModifiableMapFromIMap(imap);

    expect(modifiableMapView["a"], 1);
    modifiableMapView["a"] = 2;
    expect(modifiableMapView["a"], 2);

    expect(modifiableMapView["d"], isNull);
    modifiableMapView["d"] = 10;
    expect(modifiableMapView["d"], 10);
  });

  test("clear", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final IMap<String, int> imap = baseMap.lock;
    final ModifiableMapFromIMap<String, int> modifiableMapView = ModifiableMapFromIMap(imap);

    modifiableMapView.clear();

    expect(modifiableMapView["a"], isNull);
    expect(modifiableMapView["b"], isNull);
    expect(modifiableMapView["c"], isNull);
    expect(modifiableMapView.lock, <String, int>{}.lock);
  });

  test("remove", () {
    const Map<String, int> baseMap = {"a": 1, "b": 2, "c": 3};
    final IMap<String, int> imap = baseMap.lock;
    final ModifiableMapFromIMap<String, int> modifiableMapView = ModifiableMapFromIMap(imap);

    expect(modifiableMapView["a"], 1);
    modifiableMapView.remove("a");
    expect(modifiableMapView["a"], isNull);

    expect(modifiableMapView["d"], isNull);
    modifiableMapView.remove("d");
    expect(modifiableMapView["d"], isNull);
  });
}
