// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:collection";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:meta/meta.dart";

import "list_view_iterable.dart";

/// The [UnmodifiableListFromIList] is a relatively safe, unmodifiable [List] view that is built
/// from an [IList] or another [List]. The construction of the [UnmodifiableListFromIList] is very
/// fast, since it makes no copies of the given list items, but just uses it directly.
///
/// If you try to use methods that modify the [UnmodifiableListFromIList], like [add],
/// it will throw an [UnsupportedError].
///
/// If you create it from an [IList], it is also very fast to lock the [UnmodifiableListFromIList]
/// back into an [IList].
///
/// <br>
///
/// ## How does it compare to Dart's native [List.unmodifiable] and [UnmodifiableListView]?
///
/// [List.unmodifiable] is slow, but it's always safe, because *it is not a view*, and
/// actually creates a new list. On the other hand, both [UnmodifiableListFromIList] and
/// [UnmodifiableListView] are fast, but if you create them from a regular [List] and then modify
/// that original [List], you will also be modifying the views. Also note, if you create an
/// [UnmodifiableListFromIList] from an [IList], then it's totally safe because the original [IList]
/// can't be modified.
///
/// The only different between an [UnmodifiableListFromIList] and an [UnmodifiableListView] is that
/// [UnmodifiableListFromIList] accepts both a [List] and an [IList].
///
/// See also: [ModifiableListFromIList]
///
@immutable
class UnmodifiableListFromIList<T> extends UnmodifiableListView<T> implements CanBeEmpty {
  final Iterable<T> _items;

  /// Create an unmodifiable [List] view from an [IList].
  UnmodifiableListFromIList(IList<T>? ilist) : this._(ilist ?? IList<T>());

  /// Create an unmodifiable [List] view from another [List].
  UnmodifiableListFromIList.fromList(List<T> list) : this._(list);

  UnmodifiableListFromIList._(this._items) : super(_items);

  // Keep the nullable arguments accepted by this view.
  @override
  void operator []=(int index, T? value) => throw UnsupportedError("List is unmodifiable.");

  @override
  void add(T? value) => throw UnsupportedError("List is unmodifiable.");

  @override
  List<R> cast<R>() => T == R ? this as List<R> : _CastList<T, R>(this);

  // ListBase walks by index. On an unflushed IList each index can walk
  // the entire chain of additions. Use its sequential operations instead.
  @override
  Iterator<T> get iterator => _items.iterator;

  @override
  bool any(bool Function(T) test) => _items.any(test);

  @override
  bool every(bool Function(T) test) => _items.every(test);

  // The view can accept a wider result from combine or orElse than
  // the original collection does.
  bool get _chained => _items is IList<T> && !_items.isFlushed;

  @override
  T firstWhere(bool Function(T) test, {T Function()? orElse}) => _chained
      ? ListViewIterable(this).firstWhere(test, orElse: orElse)
      : super.firstWhere(test, orElse: orElse);

  @override
  T singleWhere(bool Function(T) test, {T Function()? orElse}) => _chained
      ? ListViewIterable(this).singleWhere(test, orElse: orElse)
      : super.singleWhere(test, orElse: orElse);

  @override
  T reduce(T Function(T, T) combine) =>
      _chained ? ListViewIterable(this).reduce(combine) : super.reduce(combine);

  @override
  void forEach(void Function(T) action) => _items.forEach(action);

  @override
  R fold<R>(R initialValue, R Function(R, T) combine) => _items.fold(initialValue, combine);

  @override
  Iterable<R> map<R>(R Function(T) f) => _items.map(f);

  @override
  Iterable<T> skip(int count) => _items.skip(count);

  @override
  Iterable<T> take(int count) => _items.take(count);

  @override
  Iterable<T> getRange(int start, int end) {
    final items = _items;
    if (items is List<T>) return items.getRange(start, end);
    RangeError.checkValidRange(start, end, length);
    return items.skip(start).take(end - start);
  }

  @override
  bool contains(Object? element) {
    for (final item in _items) {
      if (item == element) return true;
    }
    return false;
  }

  @override
  int indexOf(Object? element, [int start = 0]) =>
      _chained ? indexWhere((e) => e == element, start) : super.indexOf(element, start);

  @override
  int indexWhere(bool Function(T) test, [int start = 0]) {
    if (!_chained) return super.indexWhere(test, start);
    if (start >= length) return -1;
    var i = 0;
    for (final item in _items) {
      if (i >= start && test(item)) return i;
      i++;
    }
    return -1;
  }

  @override
  List<T> toList({bool growable = true}) {
    final items = _items;
    return List<T>.of(items is List<T> ? items : this, growable: growable);
  }

  @override
  Set<T> toSet() => Set<T>.of(_items);

  /// Locks the list, returning an *immutable* list ([IList]).
  IList<T?>? get lock {
    final items = _items;
    return items is IList<T> ? items : (items as List<T>).lock;
  }
}

// List.cast passes Object? arguments to the original list without
// reading the elements as the narrower type.
class _CastList<S, T> extends UnmodifiableListView<T> {
  final UnmodifiableListFromIList<S> source;

  _CastList(this.source) : super(source._items.cast<T>());

  @override
  bool contains(Object? element) => source.contains(element);

  @override
  List<R> cast<R>() => source.cast<R>();
}
