// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:collection";
import "dart:math";

import "package:collection/collection.dart" show ListExtensions;

/// Returns a [List] of the objects in this list in reverse order.
/// Very efficient since it returns a view, which means if you change the
/// original list this one will also change, and vice-versa.
///
/// Bulk updates consume their input once. A throwing callback or an iterable
/// that fails partway through a write can leave earlier changes in place.
///
/// Note: `List.reversed` returns an [Iterable], while this is a [List].
///
class ReversedListView<T> extends ListBase<T> {
  //
  final List<T> list;

  ReversedListView(this.list);

  @override
  T get first => list.last;

  @override
  T get last => list.first;

  @override
  int get length => list.length;

  @override
  set length(int value) {
    final oldLength = length;
    if (value < oldLength) {
      RangeError.checkNotNegative(value, 'length');
      list.removeRange(0, oldLength - value);
    } else {
      list.length = value;
      if (value > oldLength) {
        // New nulls belong at the beginning of the backing list.
        final shift = value - oldLength;
        list.setRange(shift, value, list);
        list.fillRange(0, shift);
      }
    }
  }

  @override
  T operator [](int index) => list[list.length - index - 1];

  @override
  void operator []=(int index, T value) => list[list.length - index - 1] = value;

  @override
  void add(T value) => list.insert(0, value);

  @override
  void addAll(Iterable<T> iterable) => insertAll(length, iterable);

  // Cast the backing list so that setRange still receives a List when the
  // cast view copies from itself. ListBase.cast wraps that source in an
  // Iterable and hides the overlap.
  @override
  List<R> cast<R>() => T == R ? this as List<R> : _CastReversedListView<T, R>(this);

  @override
  void clear() => list.clear();

  @override
  void fillRange(int start, int end, [T? fillValue]) =>
      list.fillRange(length - end, length - start, fillValue);

  @override
  void insert(int index, T element) => list.insert(length - index, element);

  @override
  void insertAll(int index, Iterable<T> iterable) => replaceRange(index, index, iterable);

  void _insertAll(int index, Iterable<T> iterable) {
    final n = length;
    // Append once, then rotate the affected suffix in place. For backing
    // list A B and input C, A B C -> A reverse(B) C -> A reverse(C) B.
    try {
      list.addAll(iterable);
    } catch (_) {
      if (length > n) list.length = n;
      rethrow;
    }
    if (length == n) return;
    list.reverseRange(n - index, n);
    list.reverseRange(n - index, length);
  }

  @override
  bool remove(Object? value) {
    final index = indexOf(value);
    if (index < 0) return false;
    removeAt(index);
    return true;
  }

  @override
  T removeAt(int index) => list.removeAt(list.length - 1 - index);

  @override
  T removeLast() => list.removeAt(0);

  @override
  void removeRange(int start, int end) => list.removeRange(length - end, length - start);

  @override
  void removeWhere(bool Function(T) test) => _filter(test, false);

  @override
  void retainWhere(bool Function(T) test) => _filter(test, true);

  // Compact in view order and close the gap once, even if the predicate throws.
  void _filter(bool Function(T) test, bool retainMatching) {
    final n = length;
    var read = 0;
    var write = 0;
    try {
      for (; read < n; read++) {
        final item = this[read];
        final keep = test(item) == retainMatching;
        if (length != n) throw ConcurrentModificationError(this);
        if (keep) {
          if (write != read) this[write] = item;
          write++;
        } else if (write == read) {
          // Reject fixed-length lists before overwriting any elements.
          list.length = n;
        }
      }
    } finally {
      if (write < read && length == n) removeRange(write, read);
    }
  }

  @override
  void replaceRange(int start, int end, Iterable<T> replacement) {
    RangeError.checkValidRange(start, end, length);
    if (identical(replacement, list) ||
        replacement is ReversedListView<T> && identical(replacement.list, list)) {
      _replaceWithSelf(start, end, reverse: identical(replacement, list));
      return;
    }
    if (start == end) return _insertAll(start, replacement);

    // Check growability before writing. Reuse the existing slots first so
    // that an equal-length replacement only touches the requested range.
    list.length = length;
    final items = replacement.iterator;
    while (start < end) {
      if (!items.moveNext()) return removeRange(start, end);
      this[start++] = items.current;
    }
    if (items.moveNext()) _insertAll(end, _remaining(items));
  }

  // In backing order, replacing R in A R B with the view gives A [A R B] B.
  // Grow only by the lengths of A and B, then copy the overlapping ranges.
  void _replaceWithSelf(int start, int end, {required bool reverse}) {
    final n = length;
    final prefix = n - end;
    final growth = prefix + start;
    if (growth == 0) {
      list.length = n; // replaceRange requires a growable list.
    } else {
      final fill = list.first;
      list.addAll(Iterable<T>.generate(growth, (_) => fill));
      if (start > 0) list.setRange(prefix + n, length, list, n - start);
      if (prefix > 0) list.setRange(prefix, prefix + n, list);
    }
    if (reverse) list.reverseRange(prefix, prefix + n);
  }

  Iterable<T> _remaining(Iterator<T> items) sync* {
    do {
      yield items.current;
    } while (items.moveNext());
  }

  @override
  Iterable<T> get reversed => list;

  @override
  void setAll(int index, Iterable<T> iterable) {
    if (iterable is List<T>) {
      return setRange(index, index + iterable.length, iterable);
    }
    RangeError.checkValueInInterval(index, 0, length, 'index');
    for (final item in iterable) {
      this[index++] = item;
    }
  }

  @override
  void setRange(int start, int end, Iterable<T> iterable, [int skipCount = 0]) {
    if (identical(iterable, list)) {
      RangeError.checkValidRange(start, end, length);
      list.setRange(length - end, length - start, list, skipCount);
      list.reverseRange(length - end, length - start);
      return;
    }
    if (iterable is List<T>) {
      // ListBase handles overlapping ranges without making a copy.
      return super.setRange(start, end, iterable, skipCount);
    }
    RangeError.checkValidRange(start, end, length);
    RangeError.checkNotNegative(skipCount, 'skipCount');
    if (start == end) return;

    final items = (skipCount == 0 ? iterable : iterable.skip(skipCount)).iterator;
    for (var i = start; i < end; i++) {
      if (!items.moveNext()) throw StateError('Too few elements');
      this[i] = items.current;
    }
  }

  @override
  void shuffle([Random? random]) => list.shuffle(random);

  @override
  void sort([int Function(T a, T b)? compare]) {
    if (compare == null) {
      list.sort();
      list.reverseRange(0, length);
    } else {
      list.sort((a, b) => compare(b, a));
    }
  }
}

// List.cast passes Object? arguments through unchanged. Moving existing
// elements during insertion must also work when they are not instances of T.
class _CastReversedListView<S, T> extends ReversedListView<T> {
  final ReversedListView<S> _source;

  _CastReversedListView(this._source) : super(_source.list.cast<T>());

  @override
  List<R> cast<R>() => T == R ? this as List<R> : _source.cast<R>();

  @override
  bool contains(Object? element) => _source.contains(element);

  @override
  bool remove(Object? value) => _source.remove(value);

  @override
  void _insertAll(int index, Iterable<T> iterable) => _source._insertAll(index, iterable.cast<S>());
}
