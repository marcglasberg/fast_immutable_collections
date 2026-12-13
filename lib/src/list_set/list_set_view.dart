// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:math";

import "package:collection/collection.dart" show ListExtensions;
import "package:fast_immutable_collections/fast_immutable_collections.dart";

class ListSetView<T> implements ListSet<T> {
  final Set<T> _set;

  ListSetView(this._set);

  /// Converts from JSon. Json serialization support for json_serializable with @JsonSerializable.
  factory ListSetView.fromJson(dynamic json, T Function(Object?) fromJsonT) =>
      ListSetView<T>((json as Iterable).map(fromJsonT).toSet());

  /// Converts to JSon. Json serialization support for json_serializable with @JsonSerializable.
  @override
  Object toJson(Object? Function(T) toJsonT) => map(toJsonT).toList();

  // The view shares the caller's set. All writes, including changes to
  // membership or order, must go through the original collection.
  Never _unsupported() => throw UnsupportedError("Can't modify a ListSetView.");

  @override
  bool add(T value) => _unsupported();

  @override
  void addAll(Iterable<T> elements) => _unsupported();

  @override
  bool any(Predicate<T> test) => _set.any(test);

  /// Returns a list-set of [R] instances.
  /// If this list-set contains instances which cannot be cast to [R],
  /// it will throw an error.
  @override
  ListSetView<R> cast<R>() => T == R ? this as ListSetView<R> : _CastListSetView<R>(_source);

  Set<Object?> get _source => _set;

  @override
  void clear() => _unsupported();

  @override
  bool contains(covariant T? value) => _set.contains(value);

  @override
  bool containsAll(covariant Iterable<T?> other) => _set.containsAll(other);

  @override
  Set<T> difference(Set<Object?> other) => _set.difference(other);

  @override
  T elementAt(int index) => _set.elementAt(index);

  @override
  bool every(Predicate<T> test) => _set.every(test);

  @override
  Iterable<E> expand<E>(Iterable<E> Function(T element) f) => _set.expand(f);

  @override
  T get first => _set.first;

  @override
  T get last => _set.last;

  @override
  T firstWhere(Predicate<T> test, {T Function()? orElse}) => _set.firstWhere(test, orElse: orElse);

  @override
  T lastWhere(Predicate<T> test, {T Function()? orElse}) => _set.lastWhere(test, orElse: orElse);

  @override
  E fold<E>(E initialValue, E Function(E previousValue, T element) combine) =>
      _set.fold(initialValue, combine);

  @override
  Iterable<T> followedBy(Iterable<T> other) => _set.followedBy(other);

  @override
  void forEach(void Function(T element) f) => _set.forEach(f);

  @override
  Set<T> intersection(Set<Object?> other) => _set.intersection(other);

  @override
  bool get isEmpty => _set.isEmpty;

  @override
  bool get isNotEmpty => _set.isNotEmpty;

  @override
  Iterator<T> get iterator => _set.iterator;

  @override
  String join([String separator = ""]) => _set.join(separator);

  @override
  int get length => _set.length;

  @override
  T? lookup(Object? object) => _set.lookup(object);

  @override
  Iterable<E> map<E>(E Function(T e) f) => _set.map(f);

  @override
  T reduce(T Function(T value, T element) combine) => _set.reduce(combine);

  @override
  bool remove(Object? value) => _unsupported();

  @override
  void removeAll(Iterable<Object?> elements) => _unsupported();

  @override
  void removeWhere(Predicate<T> test) => _unsupported();

  @override
  void retainAll(Iterable<Object?> elements) => _unsupported();

  @override
  void retainWhere(Predicate<T> test) => _unsupported();

  @override
  T get single => _set.single;

  @override
  T singleWhere(Predicate<T> test, {T Function()? orElse}) =>
      _set.singleWhere(test, orElse: orElse);

  @override
  Iterable<T> skip(int count) => _set.skip(count);

  @override
  Iterable<T> skipWhile(bool Function(T value) test) => _set.skipWhile(test);

  @override
  Iterable<T> take(int count) => _set.take(count);

  @override
  Iterable<T> takeWhile(bool Function(T value) test) => _set.takeWhile(test);

  @override
  List<T> toList({bool growable = true}) => _set.toList(growable: growable);

  @override
  Set<T> toSet() => _set.toSet();

  @override
  Set<T> union(Set<T> other) => _set.union(other);

  @override
  Iterable<T> where(Predicate<T> test) => _set.where(test);

  @override
  Iterable<E> whereType<E>() => _set.whereType();

  @override
  ListSet<T> operator +(List<T> other) => ListSet.of(_set.followedBy(other));

  @override
  T operator [](int index) => _set.elementAt(index);

  // Set has no positional writes. Removing and re-adding an item can
  // change its position, including when replacing the first or last item.
  @override
  void operator []=(int index, T value) => _unsupported();

  // Keep an indexed snapshot. Repeated elementAt calls on a Set would
  // make reading all values by key quadratic.
  @override
  Map<int, T> asMap() => _set.toList(growable: false).asMap();

  @override
  void fillRange(int start, int end, [T? fillValue]) => _unsupported();

  @override
  set first(T value) => _unsupported();

  @override
  Iterable<T> getRange(int start, int end) {
    RangeError.checkValidRange(start, end, length);
    final items = start == 0 ? _set : _set.skip(start);
    return items.take(end - start);
  }

  @override
  int indexOf(T element, [int start = 0]) {
    if (start >= length) return -1;
    final items = iterator;
    for (var i = 0; items.moveNext(); i++) {
      if (i >= start && items.current == element) return i;
    }
    return -1;
  }

  @override
  int indexWhere(Predicate<T> test, [int start = 0]) {
    final n = length;
    if (start >= n) return -1;
    final items = iterator;
    for (var i = 0; items.moveNext(); i++) {
      if (i >= start && test(items.current)) {
        if (length != n) throw ConcurrentModificationError(this);
        return i;
      }
    }
    return -1;
  }

  @override
  void insert(int index, T element) => _unsupported();

  @override
  void insertAll(int index, Iterable<T> iterable) => _unsupported();

  @override
  set last(T value) => _unsupported();

  @override
  int lastIndexOf(T element, [int? start]) {
    final n = length;
    final last = min(start ?? n, n - 1);
    if (last < 0) return -1;
    // A set with custom equality can contain multiple items equal by ==.
    // Keep the last match in one forward pass without copying the prefix.
    var result = -1;
    final items = iterator;
    for (var i = 0; i <= last && items.moveNext(); i++) {
      if (items.current == element) result = i;
    }
    return result;
  }

  /// Searches backwards from [start]. A negative start returns -1.
  /// A null start or one at or beyond [length] starts at the last element.
  /// A set has no reverse iterator, so only the searched prefix is buffered.
  @override
  int lastIndexWhere(Predicate<T> test, [int? start]) {
    final n = length;
    final last = min(start ?? n, n - 1);
    if (last < 0) return -1;
    return _searchBackwards(test, last, n);
  }

  int _searchBackwards(Predicate<T> test, int last, int n) {
    // Cast only when visiting an item. An earlier, incompatible element
    // must not throw if the predicate succeeds before reaching it.
    final prefix = _source.take(last + 1).toList(growable: false);
    for (var i = last; i >= 0; i--) {
      final matches = test(prefix[i] as T);
      if (length != n) throw ConcurrentModificationError(this);
      if (matches) return i;
    }
    return -1;
  }

  @override
  set length(int newLength) => _unsupported();

  @override
  T removeAt(int index) => _unsupported();

  @override
  T removeLast() => _unsupported();

  @override
  void removeRange(int start, int end) => _unsupported();

  // Replacing a range would require removing and inserting source items.
  @override
  void replaceRange(int start, int end, Iterable<T> replacement) => _unsupported();

  /// Iterates in reverse order. Each traversal buffers the set on its first
  /// step, so changes before the next traversal are visible. Changing the
  /// length during traversal throws [ConcurrentModificationError].
  @override
  Iterable<T> get reversed => _ReversedSet<T>(this);

  @override
  ListSet<T> get reversedView {
    // A live view must reflect external edits without repeated linear lookups.
    // TODO: Implement
    throw UnsupportedError("ListSetView does not support reversedView.");
  }

  // Neither setAll nor setRange can overwrite positions in an arbitrary Set.
  @override
  void setAll(int index, Iterable<T> iterable) => _unsupported();

  @override
  void setRange(int start, int end, Iterable<T> iterable, [int skipCount = 0]) => _unsupported();

  // The source determines iteration order. A sorted set, for example,
  // would restore its own order after a shuffle or sort.
  @override
  void shuffle([Random? random]) => _unsupported();

  @override
  void sort([int Function(T a, T b)? compare]) => _unsupported();

  @override
  List<T> sublist(int start, [int? end]) {
    final stop = RangeError.checkValidRange(start, end, length);
    if (start == stop) return <T>[];
    final items = start == 0 ? _set : _set.skip(start);
    return List<T>.of(items.take(stop - start));
  }
}

class _CastListSetView<T> extends ListSetView<T> {
  @override
  final Set<Object?> _source;

  _CastListSetView(this._source) : super(_source.cast<T>());

  @override
  int lastIndexOf(T element, [int? start]) => lastIndexWhere((item) => item == element, start);
}

class _ReversedSet<T> extends Iterable<T> {
  final ListSetView<T> _view;

  _ReversedSet(this._view);

  @override
  int get length => _view.length;

  @override
  bool get isEmpty => _view.isEmpty;

  @override
  T get first => _view._source.last as T;

  @override
  T get last => _view._source.first as T;

  @override
  T get single => _view._source.single as T;

  @override
  T elementAt(int index) {
    final n = length;
    RangeError.checkValidIndex(index, this, "index", n);
    return _view._source.elementAt(n - index - 1) as T;
  }

  @override
  Iterator<T> get iterator => _items().iterator;

  Iterable<T> _items() sync* {
    // Buffer once, without checking casts ahead of the consumer.
    final items = List<Object?>.of(_view._source, growable: false);
    for (var i = items.length - 1; i >= 0; i--) {
      yield items[i] as T;
      if (length != items.length) throw ConcurrentModificationError(_view);
    }
  }

  @override
  List<T> toList({bool growable = true}) {
    // Reverse the requested copy in place instead of allocating a second list.
    final result = List<T>.of(_view._set, growable: growable);
    result.reverseRange(0, result.length);
    return result;
  }
}
