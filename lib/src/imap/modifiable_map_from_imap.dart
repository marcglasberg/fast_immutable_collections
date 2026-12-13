// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:collection";

import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// The [ModifiableMapFromIMap] is a safe, modifiable [Map] that is built from an [IMap].
/// The construction of the map is fast at first, since it makes no copies of the
/// [IMap] items, but just uses it directly.
///
/// If and only if you use a method that mutates the map, like [add],
/// it will unlock internally (make a copy of all [IMap] items).
/// This is transparent to you, and will happen at most only once.
/// In other words, it will unlock the [IMap], lazily, only if necessary.
///
/// If you never mutate the map, it will be very fast to lock this map
/// back into an [IMap].
///
/// See also: [UnmodifiableMapFromIMap]
///
class ModifiableMapFromIMap<K, V> with MapMixin<K, V> implements Map<K, V>, CanBeEmpty {
  IMap<K, V>? _iMap;
  Map<K, V>? _map;
  int _keyChanges = 0;

  ModifiableMapFromIMap(IMap<K, V>? imap)
      : _iMap = imap,
        _map = imap == null ? {} : null;

  Map<K, V> get _mutable {
    if (_map == null) {
      _map = _iMap!.unlock;
      _iMap = null;
    }
    return _map!;
  }

  @override
  void operator []=(K key, V value) {
    final map = _mutable;
    final n = map.length;
    map[key] = value;
    if (n != map.length) _keyChanges++;
  }

  @override
  V? operator [](Object? key) {
    final source = _iMap;
    if (source == null) return _map![key];
    return key is K ? source[key] : null;
  }

  @override
  bool containsKey(Object? key) {
    final source = _iMap;
    return source == null ? _map!.containsKey(key) : key is K && source.containsKey(key);
  }

  @override
  bool containsValue(Object? value) => _map?.containsValue(value) ?? _iMap!.values.contains(value);

  @override
  int get length => _map?.length ?? _iMap!.length;

  @override
  bool get isEmpty => _map?.isEmpty ?? _iMap!.isEmpty;

  @override
  bool get isNotEmpty => !isEmpty;

  @override
  void clear() {
    if (isEmpty) return;
    if (_map != null) {
      _map!.clear();
    } else {
      _iMap = _iMap!.clear();
    }
    _keyChanges++;
  }

  @override
  V? remove(Object? key) {
    if (_iMap != null && !containsKey(key)) return null;
    final map = _mutable;
    final n = map.length;
    final value = map.remove(key);
    if (n != map.length) _keyChanges++;
    return value;
  }

  @override
  void removeWhere(bool Function(K, V) test) {
    final map = _map;
    if (map != null) {
      final n = map.length;
      try {
        map.removeWhere(test);
      } finally {
        if (n != map.length) _keyChanges++;
      }
      return;
    }
    // The immutable source remains stable as we remove from the copy.
    for (final entry in _iMap!.entries) {
      final changes = _keyChanges;
      final value = _map == null ? entry.value : _map![entry.key] as V;
      final removeEntry = test(entry.key, value);
      if (changes != _keyChanges) throw ConcurrentModificationError(this);
      if (removeEntry) remove(entry.key);
    }
  }

  @override
  Map<RK, RV> cast<RK, RV>() => K == RK && V == RV ? this as Map<RK, RV> : super.cast<RK, RV>();

  // After the first write the mutable map is never replaced, even on clear.
  @override
  Iterable<K> get keys => _map?.keys ?? _MapItems<K, V, K>(this, (m) => m.keys, (m) => m.keys);

  @override
  Iterable<V> get values =>
      _map?.values ?? _MapItems<K, V, V>(this, (m) => m.values, (m) => m.values);

  @override
  Iterable<MapEntry<K, V>> get entries =>
      _map?.entries ?? _MapItems<K, V, MapEntry<K, V>>(this, (m) => m.entries, (m) => m.entries);

  @override
  void forEach(void Function(K, V) action) {
    if (_map != null) return _map!.forEach(action);
    for (final entry in entries) {
      action(entry.key, entry.value);
    }
  }

  @override
  Map<K2, V2> map<K2, V2>(MapEntry<K2, V2> Function(K, V) transform) {
    if (_map != null) return _map!.map(transform);
    final result = <K2, V2>{};
    forEach((key, value) {
      final entry = transform(key, value);
      result[entry.key] = entry.value;
    });
    return result;
  }

  IMap<K, V> get lock => _iMap ?? _map!.lock;
}

class _MapItems<K, V, E> extends Iterable<E> {
  final ModifiableMapFromIMap<K, V> view;
  final Iterable<E> Function(IMap<K, V>) immutable;
  final Iterable<E> Function(Map<K, V>) mutable;

  _MapItems(this.view, this.immutable, this.mutable);

  @override
  int get length => view.length;

  @override
  Iterator<E> get iterator {
    final map = view._map;
    if (map != null) return mutable(map).iterator;
    return _MapIterator(this, immutable(view._iMap!).iterator);
  }
}

class _MapIterator<K, V, E> implements Iterator<E> {
  final _MapItems<K, V, E> items;
  final int changes;
  Iterator<E> _iterator;
  int _position = 0;

  _MapIterator(this.items, this._iterator) : changes = items.view._keyChanges;

  @override
  E get current => _iterator.current;

  @override
  bool moveNext() {
    // A value-only write preserves iteration order. Resume once at the
    // same position in the copy to observe subsequent value changes.
    if (_position >= 0) {
      if (changes != items.view._keyChanges) throw ConcurrentModificationError(items.view);
      final map = items.view._map;
      if (map == null) {
        _position++;
      } else {
        _iterator = items.mutable(map).iterator;
        for (var i = 0; i < _position; i++) {
          _iterator.moveNext();
        }
        _position = -1;
      }
    }
    return _iterator.moveNext();
  }
}
