// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:math";

import "list_map.dart";

/// A [ListMapView] lets you view a regular map as if it was a [ListMap].
/// At the moment this class is for FIC's internal use only, since a lot of
/// its methods will throw [UnsupportedError].
///
class ListMapView<K, V> implements ListMap<K, V> {
  final Map<K, V> _map;

  ListMapView(this._map);

  @override
  V? operator [](covariant K key) => _map[key];

  @override
  V? get(covariant K key) => _map[key];

  @override
  V getOrThrow(K key) {
    final value = _map[key];
    if (value != null || _map.containsKey(key)) return value as V;
    throw StateError("Key does not exist: '$key'");
  }

  // The view shares the caller's map and is read-only, even for existing keys.
  // Forwarding any write would change the original map.
  Never _unsupported() => throw UnsupportedError("Can't modify a ListMapView.");

  @override
  void operator []=(K key, V? value) => _unsupported();

  @override
  void addAll(Map other) => _unsupported();

  @override
  void addEntries(Iterable<MapEntry> newEntries) => _unsupported();

  @override
  ListMap<RK, RV> cast<RK, RV>() =>
      K == RK && V == RV ? this as ListMap<RK, RV> : ListMapView<RK, RV>(_map.cast<RK, RV>());

  @override
  void clear() => _unsupported();

  @override
  bool containsKey(covariant K? key) => _map.containsKey(key);

  @override
  bool containsValue(covariant V? value) => _map.containsValue(value);

  @override
  Iterable<MapEntry<K, V>> get entries => _map.entries;

  /// Return the key/value entry for the given [key], or throws if [key] is not in the map.
  @override
  MapEntry<K, V> entry(K key) => entryOrNull(key) ?? (throw StateError("Key not found."));

  /// Return the key/value entry for the given [key], or `null` if [key] is not in the map.
  @override
  MapEntry<K, V>? entryOrNull(K key) {
    final value = _map[key];
    if (value == null && !_map.containsKey(key)) return null;
    return MapEntry(key, value as V);
  }

  /// Return the key/value entry for the given [key].
  /// If the [key] is not in the map, return `MapEntry(key, null)`.
  @override
  MapEntry<K, V?> entryOrNullValue(K key) => MapEntry(key, _map[key]);

  @override
  void forEach(void Function(K key, V value) f) => _map.forEach(f);

  @override
  bool get isEmpty => _map.isEmpty;

  @override
  bool get isNotEmpty => _map.isNotEmpty;

  @override
  Iterable<K> get keys => _map.keys;

  @override
  int get length => _map.length;

  @override
  Map<K2, V2> map<K2, V2>(MapEntry<K2, V2> Function(K key, V value) f) => _map.map(f);

  @override
  V putIfAbsent(K key, Function() ifAbsent) => _unsupported();

  @override
  V? remove(Object? key) => _unsupported();

  @override
  void removeWhere(bool Function(K key, V value) predicate) => _unsupported();

  // Reject updates before calling user code, even if the callback would
  // return the current value.
  @override
  V update(K key, Function(V value) update, {Function()? ifAbsent}) => _unsupported();

  @override
  void updateAll(V? Function(K key, V value) update) => _unsupported();

  @override
  Iterable<V> get values => _map.values;

  @override
  MapEntry<K, V> entryAt(int index) => _map.entries.elementAt(index);

  @override
  K keyAt(int index) => _map.keys.elementAt(index);

  @override
  V valueAt(int index) => _map.values.elementAt(index);

  @override
  int indexOfKey(K key, [int start = 0]) {
    final Map<K, V> map = _map;

    if (map is ListMap<K, V>)
      return map.indexOfKey(key, start);
    else {
      int count = 0;
      for (final K _key in _map.keys) {
        if (count >= start && key == _key) return count;
        count++;
      }
      return -1;
    }
  }

  // Both shuffle and sort would require a separate key order. The view
  // always follows the backing map's iteration order.
  @override
  void shuffle([Random? random]) => _unsupported();

  @override
  void sort([int Function(K a, K b)? compare]) => _unsupported();

  // Map has no positional insertion, and adding a key would resize the source.
  @override
  void insert(int index, K key, V value) => _unsupported();
}
