// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:collection";

import "package:collection/collection.dart" show DelegatingList, ListExtensions;
import "package:fast_immutable_collections/fast_immutable_collections.dart";

import "list_view_iterable.dart";

/// The [ModifiableListFromIList] is a safe, modifiable [List] that is built from an [IList].
/// The construction of the list is fast at first, since it makes no copies of the
/// [IList] items, but just uses it directly.
///
/// If and only if you use a method that mutates the list, like [add],
/// it will unlock internally (make a copy of all [IList] items).
/// This is transparent to you, and will happen at most only once.
/// In other words, it will unlock the [IList], lazily, only if necessary.
///
/// If you never mutate the list, it will be very fast to lock this list
/// back into an [IList].
///
/// Bulk edits consume lazy input once. If the input or a predicate throws,
/// earlier changes may already have been applied.
///
/// See also: [UnmodifiableListFromIList]
///
class ModifiableListFromIList<T> with ListMixin<T> implements List<T>, CanBeEmpty {
  //
  IList<T>? _iList;
  List<T>? _list;

  ModifiableListFromIList(IList<T>? ilist)
      : _iList = ilist,
        _list = (ilist == null) ? [] : null;

  List<T> get _mutable {
    if (_list == null) {
      _list = _iList!.unlock;
      _iList = null;
    }
    return _list!;
  }

  @override
  T operator [](int index) => _list != null ? _list![index] : _iList![index];

  @override
  void operator []=(int index, T value) {
    if (_list == null) RangeError.checkValidIndex(index, this);
    _mutable[index] = value;
  }

  @override
  int get length => _list?.length ?? _iList!.length;

  @override
  set length(int newLength) {
    if (_list == null) {
      RangeError.checkNotNegative(newLength, "length");
      if (length == newLength) return;
      if (newLength == 0) return clear();
    }
    _mutable.length = newLength;
  }

  @override
  void clear() {
    if (_list != null) {
      _list!.clear();
    } else if (_iList!.isNotEmpty) {
      _iList = _iList!.clear();
    }
  }

  @override
  void add(T value) => _mutable.add(value);

  @override
  void addAll(Iterable<T> values) {
    if (identical(values, this)) return insertAll(length, values);
    if (values is List<T>) {
      if (values.isNotEmpty) _mutable.addAll(values);
    } else {
      for (final item in values) {
        add(item);
      }
    }
  }

  @override
  List<R> cast<R>() => T == R ? this as List<R> : _CastList<T, R>(this);

  @override
  List<T> toList({bool growable = true}) => List<T>.of(_list ?? this, growable: growable);

  @override
  Set<T> toSet() => Set<T>.of(_list ?? _iList!);

  // When the source is a chain, avoid walking it again for every index.
  // Keep lazy results tied to this view across the first write.
  bool get _chained => _iList != null && !_iList!.isFlushed;

  @override
  bool any(bool Function(T) test) => _chained ? ListViewIterable(this).any(test) : super.any(test);

  @override
  bool every(bool Function(T) test) =>
      _chained ? ListViewIterable(this).every(test) : super.every(test);

  @override
  T reduce(T Function(T, T) combine) =>
      _chained ? ListViewIterable(this).reduce(combine) : super.reduce(combine);

  @override
  T firstWhere(bool Function(T) test, {T Function()? orElse}) => _chained
      ? ListViewIterable(this).firstWhere(test, orElse: orElse)
      : super.firstWhere(test, orElse: orElse);

  @override
  T singleWhere(bool Function(T) test, {T Function()? orElse}) => _chained
      ? ListViewIterable(this).singleWhere(test, orElse: orElse)
      : super.singleWhere(test, orElse: orElse);

  @override
  Iterator<T> get iterator {
    if (_list != null) return _list!.iterator;
    return _chained ? _ChainIterator<T>(this, _iList!) : super.iterator;
  }

  @override
  Iterable<R> map<R>(R Function(T) f) => _chained ? ListViewIterable<T>(this).map(f) : super.map(f);

  @override
  Iterable<T> getRange(int start, int end) {
    if (!_chained) return super.getRange(start, end);
    RangeError.checkValidRange(start, end, length);
    return skip(start).take(end - start);
  }

  @override
  Iterable<T> skip(int count) =>
      _chained ? ListViewIterable<T>(this).skip(count) : super.skip(count);

  @override
  Iterable<T> take(int count) =>
      _chained ? ListViewIterable<T>(this).take(count) : super.take(count);

  @override
  void forEach(void Function(T) action) {
    for (final item in this) {
      action(item);
    }
  }

  @override
  R fold<R>(R initialValue, R Function(R, T) combine) {
    var result = initialValue;
    for (final item in this) {
      result = combine(result, item);
    }
    return result;
  }

  @override
  bool contains(Object? element) {
    for (final item in this) {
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
    var i = 0;
    for (final item in this) {
      if (i >= start && test(item)) return i;
      i++;
    }
    return -1;
  }

  @override
  bool remove(Object? value) {
    if (_list != null) return _list!.remove(value);
    final index = indexOf(value);
    if (index < 0) return false;
    removeAt(index);
    return true;
  }

  @override
  T removeAt(int index) {
    if (_list == null) RangeError.checkValidIndex(index, this);
    return _mutable.removeAt(index);
  }

  @override
  void removeRange(int start, int end) {
    RangeError.checkValidRange(start, end, length);
    if (start == end) return;
    if (start == 0 && end == length) return clear();
    _mutable.removeRange(start, end);
  }

  @override
  void removeWhere(bool Function(T) test) => _filter(test, false);

  @override
  void retainWhere(bool Function(T) test) => _filter(test, true);

  // Compact after the first rejection. On failure keep the unvisited tail.
  void _filter(bool Function(T) test, bool retain) {
    var read = 0;
    var write = 0;
    final n = length;
    try {
      for (final item in this) {
        final keep = test(item) == retain;
        if (_list != null && _list!.length != n) throw ConcurrentModificationError(this);
        if (keep) {
          if (read != write) this[write] = item;
          write++;
        }
        read++;
      }
    } finally {
      if (write < read && length == n) removeRange(write, read);
    }
  }

  @override
  void insert(int index, T element) {
    RangeError.checkValueInInterval(index, 0, length, "index");
    _mutable.insert(index, element);
  }

  @override
  void insertAll(int index, Iterable<T> iterable) => replaceRange(index, index, iterable);

  @override
  void replaceRange(int start, int end, Iterable<T> replacement) {
    final n = length;
    RangeError.checkValidRange(start, end, n);
    if (identical(replacement, this)) {
      // Grow by the net increase, then move the suffix and the original
      // list using overlapping copies. No temporary copy is needed.
      if (start == 0 && end == n) return;
      final list = _mutable;
      final growth = start + n - end;
      for (var i = 0; i < growth; i++) {
        list.add(list.first);
      }
      list.setRange(start + n, list.length, list, end);
      list.setRange(start, start + n, list);
      return;
    }
    if (replacement is List<T> && replacement is! ListSetView<T>) {
      if (start != end || replacement.isNotEmpty) _mutable.replaceRange(start, end, replacement);
      return;
    }

    final items = replacement.iterator;
    while (start < end) {
      if (!items.moveNext()) return removeRange(start, end);
      this[start++] = items.current;
    }
    if (!items.moveNext()) return;
    // Append the surplus once and rotate it into place.
    final list = _mutable;
    try {
      do {
        list.add(items.current);
      } while (items.moveNext());
    } catch (_) {
      if (list.length > n) list.length = n;
      rethrow;
    }
    if (end < n) {
      list.reverseRange(end, n);
      list.reverseRange(n, list.length);
      list.reverseRange(end, list.length);
    }
  }

  @override
  void setAll(int index, Iterable<T> iterable) {
    if (iterable is List<T>) return setRange(index, index + iterable.length, iterable);
    RangeError.checkValueInInterval(index, 0, length, "index");
    for (final item in iterable) {
      this[index++] = item;
    }
  }

  @override
  void setRange(int start, int end, Iterable<T> iterable, [int skipCount = 0]) {
    RangeError.checkValidRange(start, end, length);
    RangeError.checkNotNegative(skipCount, "skipCount");
    if (start == end) return;
    // A ListSetView reads by index in O(n), so copy it sequentially.
    if (iterable is List<T> && iterable is! ListSetView<T>) {
      if (iterable.length - skipCount < end - start) throw StateError("Too few elements");
      if (identical(iterable, this) && start == skipCount) return;
      final list = _mutable;
      list.setRange(start, end, identical(iterable, this) ? list : iterable, skipCount);
      return;
    }
    final items = (skipCount == 0 ? iterable : iterable.skip(skipCount)).iterator;
    for (var i = start; i < end; i++) {
      if (!items.moveNext()) throw StateError("Too few elements");
      this[i] = items.current;
    }
  }

  /// Locks the list, returning an *immutable* list ([IList]).
  IList<T> get lock => _iList ?? IList<T>(_list);
}

class _ChainIterator<T> implements Iterator<T> {
  final ModifiableListFromIList<T> view;
  final IList<T> source;
  final Iterator<T> items;
  int index = -1;
  late final int length = source.length;
  late T _current;

  _ChainIterator(this.view, this.source) : items = source.iterator;

  @override
  T get current => _current;

  @override
  bool moveNext() {
    if (identical(source, view._iList)) {
      if (!items.moveNext()) return false;
      index++;
      _current = items.current;
    } else {
      if (length != view.length) throw ConcurrentModificationError(view);
      if (++index >= length) return false;
      _current = view[index];
    }
    return true;
  }
}

// The SDK cast wrapper hides a self-copy inside a non-list Iterable.
class _CastList<S, T> extends DelegatingList<T> {
  final ModifiableListFromIList<S> source;
  _CastList(this.source) : super(List.castFrom<S, T>(source));

  @override
  List<R> cast<R>() => source.cast<R>();

  @override
  bool contains(Object? element) => source.contains(element);

  @override
  void setRange(int start, int end, Iterable<T> iterable, [int skipCount = 0]) {
    if (identical(iterable, this)) {
      source.setRange(start, end, source, skipCount);
    } else {
      super.setRange(start, end, iterable, skipCount);
    }
  }
}
