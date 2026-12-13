// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:collection";
import "dart:math";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fast_immutable_collections/src/iterator/iterator_flat.dart";

/// A [ListSet] is, at the same time:
/// 1) A mutable, fixed-sized, ordered, [Set].
/// 2) A mutable, fixed-sized, [List], in which values can't repeat.
///
/// When viewed as a [Set] and compared to a [LinkedHashSet], a [ListSet] is also ordered and has a
/// similar performance. But a [ListSet] takes less memory and can be sorted, just like a list.
/// Also, you can directly get its items by index. The disadvantage, of course, is that [ListSet]
/// has a fixed size, while a [LinkedHashSet] does not.
///
/// The [ListSet] is efficient both as a [List] and as a [Set]. So, for example, it has an
/// efficient [sort] method, while a [LinkedHashSet] would force you to turn it into a [List],
/// then sort it, than turn it back into a [Set].
///
class ListSet<T> implements Set<T>, List<T> {
  late Set<T> _set;
  late List<T> _list;

  ListSet.empty() {
    _set = HashSet();
    _list = List.empty(growable: false);
  }

  /// Create a [ListSet] from the [items] iterable.
  ///
  /// If [sort] is true, it will be sorted with [compare], if provided,
  /// or with [compareObject] if not provided. If [sort] is false,
  /// [compare] will be ignored.
  ///
  ListSet.of(
    Iterable<T> items, {
    bool sort = false,
    int Function(T a, T b)? compare,
  }) : assert(compare == null || sort == true) {
    _set = HashSet();
    _list = List.of(items.where((item) => _set.add(item)), growable: false);
    if (sort) _list.sort(compare ?? compareObject);
  }

  ListSet._(this._set, this._list) : assert(_set.length == _list.length);

  /// Converts from JSon. Json serialization support for json_serializable with @JsonSerializable.
  factory ListSet.fromJson(dynamic json, T Function(Object?) fromJsonT) =>
      ListSet<T>.of((json as Iterable).map(fromJsonT));

  /// Converts to JSon. Json serialization support for json_serializable with @JsonSerializable.
  Object toJson(Object? Function(T) toJsonT) => map(toJsonT).toList();

  @override
  bool add(T value) {
    throw UnsupportedError("Can't add to a ListSet.");
  }

  @override
  void addAll(Iterable<T> elements) {
    throw UnsupportedError("Can't add to a ListSet.");
  }

  @override
  bool any(Predicate<T> test) => _list.any(test);

  @override
  ListSet<E> cast<E>() => _CastListSet<T, E>(this);

  @override
  void clear() {
    throw UnsupportedError("Can't clear a ListSet.");
  }

  @override
  bool contains(covariant T? value) => _set.contains(value);

  @override
  bool containsAll(covariant Iterable<T?> other) => _set.containsAll(other);

  @override
  Set<T> difference(covariant Set<T?> other) => _set.difference(other);

  @override
  Set<T> intersection(covariant Set<T?> other) => _set.intersection(other);

  @override
  Set<T> union(covariant Set<T> other) => _set.union(other);

  @override
  T elementAt(int index) => _list[index];

  @override
  bool every(Predicate<T> test) => _list.every(test);

  @override
  Iterable<E> expand<E>(Iterable<E> Function(T element) f) => _list.expand(f);

  @override
  T get first => _list.first;

  @override
  T get last => _list.last;

  @override
  T firstWhere(Predicate<T> test, {T Function()? orElse}) => _list.firstWhere(test, orElse: orElse);

  @override
  T lastWhere(Predicate<T> test, {T Function()? orElse}) => _list.lastWhere(test, orElse: orElse);

  @override
  E fold<E>(E initialValue, E Function(E previousValue, T element) combine) =>
      _list.fold(initialValue, combine);

  @override
  Iterable<T> followedBy(Iterable<T> other) => _list.followedBy(other);

  @override
  void forEach(void Function(T element) f) => _list.forEach(f);

  @override
  bool get isEmpty => _list.isEmpty;

  @override
  bool get isNotEmpty => _list.isNotEmpty;

  @override
  Iterator<T> get iterator => IteratorFlat(_list.iterator);

  @override
  String join([String separator = ""]) => _list.join(separator);

  @override
  int get length => _list.length;

  @override
  T? lookup(Object? object) => _set.lookup(object);

  @override
  Iterable<E> map<E>(E Function(T e) f) => _list.map(f);

  @override
  T reduce(T Function(T value, T element) combine) => _list.reduce(combine);

  @override
  bool remove(Object? value) {
    throw UnsupportedError("Can't remove from a ListSet.");
  }

  @override
  void removeAll(Iterable<Object?> elements) {
    throw UnsupportedError("Can't removeAll from a ListSet.");
  }

  @override
  void removeWhere(Predicate<T> test) {
    throw UnsupportedError("Can't removeWhere from a ListSet.");
  }

  @override
  void retainAll(Iterable<Object?> elements) {
    throw UnsupportedError("Can't retainAll from a ListSet.");
  }

  @override
  void retainWhere(Predicate<T> test) {
    throw UnsupportedError("Can't retainWhere from a ListSet.");
  }

  @override
  T get single => _list.single;

  @override
  T singleWhere(Predicate<T> test, {T Function()? orElse}) =>
      _list.singleWhere(test, orElse: orElse);

  @override
  Iterable<T> skip(int count) => _list.skip(count);

  @override
  Iterable<T> skipWhile(bool Function(T value) test) => _list.skipWhile(test);

  @override
  Iterable<T> take(int count) => _list.take(count);

  @override
  Iterable<T> takeWhile(bool Function(T value) test) => _list.takeWhile(test);

  @override
  List<T> toList({bool growable = true}) => _list.toList(growable: growable);

  @override
  Set<T> toSet() => _list.toSet();

  @override
  Iterable<T> where(Predicate<T> test) => _list.where(test);

  /// Returns the elements of type [E] in iteration order.
  ///
  /// When compiled to JavaScript, `whereType<double>()` also includes integers.
  /// See [Numbers in Dart](https://dart.dev/resources/language/number-representation).
  @override
  Iterable<E> whereType<E>() => _list.whereType();

  @override
  ListSet<T> operator +(List<T> other) => ListSet.of(_list.followedBy(other));

  @override
  T operator [](int index) => _list[index];

  /// Replaces the item at [index] without changing the order of other items.
  /// Throws [ArgumentError] if [value] already occurs at another index.
  @override
  void operator []=(int index, T value) {
    final previous = _list[index];
    if (identical(previous, value)) return;
    if (_set.contains(value) && previous != value) {
      throw ArgumentError.value(value, "value", "Already present at another index");
    }

    // Even equal objects must be replaced so that lookup returns the new one.
    if (!_set.remove(previous)) {
      // A non-reflexive value such as double.nan cannot be removed by equality.
      _list[index] = value;
      _set
        ..clear()
        ..addAll(_list);
      return;
    }
    try {
      _set.add(value);
    } catch (_) {
      _set.add(previous);
      rethrow;
    }
    _list[index] = value;
  }

  @override
  Map<int, T> asMap() => _list.asMap();

  @override
  void fillRange(int start, int end, [T? fillValue]) {
    throw UnsupportedError("Can't fillRange from a ListSet.");
  }

  /// Replaces the first item using the same uniqueness check as [operator []=].
  @override
  set first(T value) {
    if (isEmpty) throw StateError("No element");
    this[0] = value;
  }

  @override
  Iterable<T> getRange(int start, int end) => _list.getRange(start, end);

  @override
  int indexOf(T element, [int start = 0]) => _list.indexOf(element, start);

  @override
  int indexWhere(Predicate<T> test, [int start = 0]) => _list.indexWhere(test, start);

  @override
  void insert(int index, T element) {
    throw UnsupportedError("Can't insert in a ListSet.");
  }

  @override
  void insertAll(int index, Iterable<T> iterable) {
    throw UnsupportedError("Can't insertAll in a ListSet.");
  }

  /// Replaces the last item using the same uniqueness check as [operator []=].
  @override
  set last(T value) {
    if (isEmpty) throw StateError("No element");
    this[length - 1] = value;
  }

  @override
  int lastIndexOf(T element, [int? start]) => _list.lastIndexOf(element, start);

  /// Searches backwards from [start]. A negative start returns -1.
  /// A null start or one at or beyond [length] starts at the last element.
  @override
  int lastIndexWhere(Predicate<T> test, [int? start]) =>
      // JSArray does not clamp an out-of-range start like ListBase does.
      _list.lastIndexWhere(test, start != null && start >= length ? null : start);

  @override
  set length(int newLength) {
    throw UnsupportedError("Can't set the length of a ListSet.");
  }

  @override
  T removeAt(int index) {
    throw UnsupportedError("Can't removeAt from a ListSet.");
  }

  @override
  T removeLast() {
    throw UnsupportedError("Can't removeLast from a ListSet.");
  }

  @override
  void removeRange(int start, int end) {
    throw UnsupportedError("Can't removeRange from a ListSet.");
  }

  @override
  void replaceRange(int start, int end, Iterable<T> replacement) {
    // Any replacement must preserve both the length and the uniqueness of the items.
    // TODO: Implement
    throw UnsupportedError("ListSet does not support replaceRange.");
  }

  @override
  Iterable<T> get reversed => _list.reversed;

  ListSet<T> get reversedView => ListSet._(_set, ReversedListView(_list));

  @override
  void setAll(int index, Iterable<T> iterable) {
    // Check uniqueness across the whole update so valid swaps are allowed.
    // TODO: Implement
    throw UnsupportedError("ListSet does not support setAll.");
  }

  @override
  void setRange(int start, int end, Iterable<T> iterable, [int skipCount = 0]) {
    // Overlapping writes must keep the list and membership set in sync.
    // TODO: Implement
    throw UnsupportedError("ListSet does not support setRange.");
  }

  @override
  void shuffle([Random? random]) {
    _list.shuffle(random);
  }

  @override
  void sort([int Function(T a, T b)? compare]) {
    _list.sort(compare);
  }

  @override
  List<T> sublist(int start, [int? end]) => _list.sublist(start, end);

  /// Creates a [ListSet] form the given [set].
  /// If the [set] is already of type [ListSet], return the same instance.
  /// This is unsafe because a [ListSetView] is fixed size, but the given [set] may not.
  static ListSet<T> unsafeView<T>(Set<T> set) => (set is ListSet<T>) ? set : ListSetView<T>(set);
}

// Write through the original type so a narrow cast can replace an item
// without having to cast the old value, and a bad write fails before removal.
class _CastListSet<S, T> extends ListSet<T> {
  final ListSet<S> _source;

  _CastListSet(this._source) : super._(_source._set.cast<T>(), _source._list.cast<T>());

  @override
  void operator []=(int index, T value) => _source[index] = value as S;

  @override
  ListSet<R> cast<R>() => _source.cast<R>();

  @override
  ListSet<T> get reversedView => _source.reversedView.cast<T>();
}
