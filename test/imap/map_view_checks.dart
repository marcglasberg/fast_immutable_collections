import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:test/test.dart";

void checkMapReads(Map<String?, int?> Function(IMap<String?, int?>) create) {
  for (final source in <Map<String?, int?>>[
    {},
    {null: null},
    {"b": 2, null: 1, "a": null}
  ]) {
    test("Map reads, nulls and copies for $source", () {
      final view = create(source.lock);
      expect(view.cast<String?, int?>(), same(view));
      expect(view.cast<Object?, Object?>(), source);
      expect(view.length, source.length);
      expect(view.isEmpty, source.isEmpty);
      expect(view.isNotEmpty, source.isNotEmpty);
      expect(view.keys, source.keys);
      expect(view.values, source.values);
      expect(
          view.entries.map((e) => (e.key, e.value)), source.entries.map((e) => (e.key, e.value)));
      expect(view.toString(), source.toString());
      for (final key in ["a", "b", "missing", null]) {
        expect(view[key], source[key]);
        expect(view.containsKey(key), source.containsKey(key));
      }
      final Map<Object?, Object?> wide = view;
      expect(wide.containsKey(3), isFalse);
      for (final value in [null, 1, 2, 9, "x"]) {
        expect(view.containsValue(value), source.containsValue(value));
      }
      final visited = <String?, int?>{};
      view.forEach((key, value) => visited[key] = value);
      expect(visited.keys, source.keys);
      expect(visited, source);
      final mapped = view.map((k, v) => MapEntry(0, k));
      expect(mapped, source.map((k, v) => MapEntry(0, k)));
      mapped.clear();
      expect(view, source);
    });
  }

  test("traversals do not look up each key in the addition chain", () {
    var source = IMap<String?, int?>();
    for (var i = 0; i < 25; i++) {
      source = source.add("$i", i);
    }
    final view = create(source);
    final all = List.generate(25, (i) => i);
    expect(view.values.toList(), all);
    expect(view.entries.map((e) => e.value).toList(), all);
    final seen = <int?>[];
    view.forEach((k, v) => seen.add(v));
    expect(seen, all);
    expect(view.map((k, v) => MapEntry(v, k)).keys, all);
    expect(source.isFlushed, isFalse);
  });
}
