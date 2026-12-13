// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:collection";

import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// The [ModifiableSetFromISet] is a safe, modifiable [Set] that is built from an [ISet].
/// The construction of the set is fast at first, since it makes no copies of the
/// [ISet] items, but just uses it directly.
///
/// If and only if you use a method that mutates the set, like [add],
/// it will unlock internally (make a copy of all [ISet] items).
/// This is transparent to you, and will happen at most only once.
/// In other words, it will unlock the [ISet], lazily, only if necessary.
///
/// If you never mutate the set, it will be very fast to lock this set
/// back into an [ISet].
///
/// See also: [UnmodifiableSetFromISet]
///
class ModifiableSetFromISet<T> with SetMixin<T> implements Set<T>, CanBeEmpty {
  ISet<T>? _iSet;
  Set<T>? _set;

  ModifiableSetFromISet(ISet<T>? iset)
      : _iSet = iset,
        _set = iset == null ? {} : null;

  Set<T> get _mutable {
    if (_set == null) {
      _set = _iSet!.unlock;
      _iSet = null;
    }
    return _set!;
  }

  @override
  bool add(T value) {
    if (_iSet != null && _iSet!.contains(value)) return false;
    return _mutable.add(value);
  }

  @override
  bool contains(covariant T? element) => _iSet?.contains(element) ?? _set!.contains(element);

  @override
  T? lookup(covariant T element) {
    final iSet = _iSet;
    return iSet != null ? iSet.lookup(element) : _set!.lookup(element);
  }

  @override
  bool remove(Object? value) {
    if (_iSet != null && (value is! T || !_iSet!.contains(value))) return false;
    return _mutable.remove(value);
  }

  @override
  void clear() {
    if (_set != null) {
      _set!.clear();
    } else if (_iSet!.isNotEmpty) {
      _set = <T>{};
      _iSet = null;
    }
  }

  @override
  void addAll(Iterable<T> elements) {
    if (identical(elements, this)) return;
    if (_iSet != null && !_iSet!.isFlushed) {
      _editChain(elements, addItems: true);
    } else {
      super.addAll(elements);
    }
  }

  @override
  void removeAll(Iterable<Object?> elements) {
    if (identical(elements, this)) return clear();
    if (_iSet != null && !_iSet!.isFlushed) {
      _editChain(elements, addItems: false);
    } else {
      super.removeAll(elements);
    }
  }

  // Checking every input against a deep chain can be quadratic. Use
  // one hash table and adopt it only if an edit actually succeeds.
  void _editChain(Iterable<Object?> elements, {required bool addItems}) {
    Set<T>? copy;
    for (final element in elements) {
      final set = _set ?? (copy ??= _iSet!.unlock);
      if (addItems ? set.add(element as T) : set.remove(element)) {
        _set = set;
        _iSet = null;
      }
    }
  }

  @override
  void retainAll(Iterable<Object?> elements) {
    if (identical(elements, this)) return;
    // Use this set's equality, even when elements has a custom equality.
    final remaining = toSet();
    for (final item in elements) {
      remaining.remove(item);
    }
    if (remaining.isEmpty) return;
    if (remaining.length == length) return clear();
    _mutable.removeAll(remaining);
  }

  @override
  void removeWhere(bool Function(T) test) => _filter(test, true);

  @override
  void retainWhere(bool Function(T) test) => _filter(test, false);

  // Until the first removal the source stays shared. Afterwards it is
  // still safe to iterate it while removing from the private copy.
  void _filter(bool Function(T) test, bool removeMatching) {
    final source = _iSet;
    if (source == null) {
      if (removeMatching) {
        _set!.removeWhere(test);
      } else {
        _set!.retainWhere(test);
      }
      return;
    }
    var remaining = source.length;
    Set<T>? copy;
    for (final item in source) {
      final remove = test(item) == removeMatching;
      if (!identical(_set, copy) || (copy != null && copy.length != remaining)) {
        throw ConcurrentModificationError(this);
      }
      if (remove) {
        (copy ??= _mutable).remove(item);
        remaining--;
      }
    }
  }

  @override
  Iterator<T> get iterator => _set?.iterator ?? _SetIterator<T>(this, _iSet!.iterator);

  @override
  Set<R> cast<R>() => T == R ? this as Set<R> : super.cast<R>();

  @override
  Set<T> toSet() {
    final source = _iSet;
    if (source == null) return _set!.toSet();
    return Set<T>.of(source.config.sort ? source.flush : source);
  }

  @override
  Set<T> intersection(Set<Object?> other) => {
        for (final item in this)
          if (other.contains(item)) item
      };

  @override
  Set<T> difference(Set<Object?> other) => {
        for (final item in this)
          if (!other.contains(item)) item
      };

  @override
  int get length => _iSet?.length ?? _set!.length;

  ISet<T?> get lock => _iSet ?? ISet<T?>(_set);
}

// Native iterators detect changes after detachment. An iterator created
// before it must also reject the first structural change.
class _SetIterator<T> implements Iterator<T> {
  final ModifiableSetFromISet<T> view;
  final Iterator<T> items;

  _SetIterator(this.view, this.items);

  @override
  T get current => items.current;

  @override
  bool moveNext() {
    if (view._set != null) throw ConcurrentModificationError(view);
    return items.moveNext();
  }
}
