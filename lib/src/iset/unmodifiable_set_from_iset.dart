// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:collection";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:meta/meta.dart";

import 'iset.dart';

/// The [UnmodifiableSetFromISet] is a relatively safe, unmodifiable [Set] view that is built from
/// an [ISet] or another [Set]. The construction of the [UnmodifiableSetFromISet] is very fast,
/// since it makes no copies of the given set items, but just uses it directly.
///
/// If you try to use methods that modify the [UnmodifiableSetFromISet], like [add],
/// it will throw an [UnsupportedError].
///
/// If you create it from an [ISet], it is also very fast to lock the [UnmodifiableSetFromISet]
/// back into an [ISet].
///
/// <br>
///
/// ## How does it compare to [UnmodifiableSetView] from `package:collection`?
///
/// The only different between an [UnmodifiableSetFromISet] and an [UnmodifiableSetView] is that
/// [UnmodifiableSetFromISet] accepts both a [Set] and an [ISet]. Note both are views, so they
/// are fast to create, but if you create them from a regular [Set] and then modify that original
/// [Set], you will also be modifying the views. Also note, if you create an
/// [UnmodifiableSetFromISet] from an [ISet], then it's totally safe because the original [ISet]
/// can't be modified.
///
/// See also: [ModifiableSetFromISet]
///
@immutable
class UnmodifiableSetFromISet<T> with SetMixin<T> implements Set<T>, CanBeEmpty {
  final ISet<T>? _iSet;
  final Set<T>? _set;

  /// Create an unmodifiable [Set] view of type [UnmodifiableSetFromISet], from an [iset].
  UnmodifiableSetFromISet(ISet<T>? iset)
      : _iSet = iset ?? ISetImpl.empty<T>(),
        _set = null;

  /// Create an unmodifiable [Set] view of type [UnmodifiableSetFromISet], from another [Set].
  UnmodifiableSetFromISet.fromSet(Set<T> set)
      : _iSet = null,
        _set = set;

  @override
  bool add(T value) => _unsupported();

  @override
  void addAll(Iterable<T> elements) => _unsupported();

  @override
  void clear() => _unsupported();

  @override
  void removeAll(Iterable<Object?> elements) => _unsupported();

  @override
  void retainAll(Iterable<Object?> elements) => _unsupported();

  @override
  void removeWhere(bool Function(T) test) => _unsupported();

  @override
  void retainWhere(bool Function(T) test) => _unsupported();

  Never _unsupported() => throw UnsupportedError("Set is unmodifiable.");

  @override
  bool contains(covariant T? element) => _iSet?.contains(element) ?? _set!.contains(element);

  @override
  T? lookup(covariant T element) {
    final ISet<T>? iSet = _iSet;
    return (iSet != null) ? iSet.lookup(element) : _set!.lookup(element);
  }

  @override
  bool remove(covariant Object value) => _unsupported();

  @override
  Iterator<T> get iterator => _set?.iterator ?? _iSet!.iterator;

  @override
  Set<T> toSet() {
    final source = _iSet;
    if (source == null) return _set!.toSet();
    return Set<T>.of(source.config.sort ? source.flush : source);
  }

  // Preserve the equality of a native source. For an ISet, build only
  // the result instead of copying everything and then removing items.
  @override
  Set<T> intersection(Set<Object?> other) =>
      _set?.intersection(other) ??
      {
        for (final item in _iSet!)
          if (other.contains(item)) item
      };

  @override
  Set<T> difference(Set<Object?> other) =>
      _set?.difference(other) ??
      {
        for (final item in _iSet!)
          if (!other.contains(item)) item
      };

  @override
  Set<R> cast<R>() => T == R ? this as Set<R> : super.cast<R>();

  @override
  int get length => _iSet?.length ?? _set!.length;

  ISet<T> get lock => _iSet ?? _set!.lock;
}
