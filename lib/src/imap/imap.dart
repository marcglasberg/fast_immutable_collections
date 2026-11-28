// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

import "dart:collection";
import "dart:math";

import "package:collection/collection.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fast_immutable_collections/src/base/hash.dart";
import "package:fast_immutable_collections/src/iterator/chain_iterator.dart";
import "package:meta/meta.dart";

import "m_add.dart";
import "m_add_all.dart";
import "m_flat.dart";
import "m_replace.dart";

/// This is an [IMap] which is always empty.
@immutable
class IMapEmpty<K, V> // ignore: must_be_immutable
    extends IMap<K, V> {
  /// Creates an empty map. In most cases, you should use `const IMap.empty()`.
  ///
  /// IMPORTANT: You must always use the `const` keyword.
  /// It's always wrong to use an `IMapEmpty()` which is not constant.
  @literal
  const IMapEmpty._([this.config = const ConfigMap()]) : super._gen();

  @override
  final ConfigMap config;

  /// An empty map is always flushed, by definition.
  @override
  bool get isFlushed => true;

  /// Nothing happens when you flush a empty map, by definition.
  @override
  IMapEmpty<K, V> get flush => this;

  /// An empty map is always empty, by definition
  @override
  bool get isEmpty => true;

  /// An empty map is always empty, by definition
  @override
  bool get isNotEmpty => false;

  /// An empty map does not contain anything, by definition
  @override
  bool contains(K key, V value) => false;

  /// An empty map does not contain anything, by definition
  @override
  bool containsKey(K? key) => false;

  /// An empty map does not contain anything, by definition
  @override
  bool containsValue(V? value) => false;

  /// An empty map does not contain anything, by definition
  @override
  bool containsEntry(MapEntry<K, V> entry) => false;

  /// An empty map is always of length `0`, by definition
  @override
  int get length => 0;

  /// An empty map is always the cleared version of itself, by definition
  @override
  IMapEmpty<K, V> clear() => this;

  @override
  int get _counter => 0;

  @override
  M<K, V> get _m => MFlat<K, V>.unsafe({});

  /// Hash codes must be the same for objects that are equal to each other
  /// according to operator ==.
  @override
  int? get _hashCode {
    // All empty collections with the same config are equal, also when comparing by identity.
    return hash2(const MapEquality<dynamic, dynamic>().hash({}), config.hashCode);
  }

  @override
  set _hashCode(int? value) {}

  @override
  Map<Object, Object?>? get _cache => null;

  @override
  set _cache(Map<Object, Object?>? value) {}

  @override
  bool same(IMap<K, V>? other) =>
      (other != null) &&
      (other is IMapEmpty || (other is IMapConst && (other as IMapConst)._map.isEmpty)) &&
      (config == other.config);
}

/// This is an [IMap] which can be made constant.
/// Note: Don't ever use it without the "const" keyword, because it will be unsafe.
///
@immutable
class IMapConst<K, V> // ignore: must_be_immutable
    extends IMap<K, V> {
  //
  /// To create an empty constant IMap: `const IMapConst({})`.
  /// To create a constant map with entries: `const IMapConst({1:'a', 2:'b', 3:'c'})`.
  ///
  /// IMPORTANT: You must always use the `const` keyword.
  /// It's ALWAYS wrong to use an `IMapConst` which is not constant.
  ///
  @literal
  const IMapConst(this._map,
      // Note: The _map can't be optional. This doesn't work: [this._map = const {}]
      // because when you do this _map will be Map<Never, Never> which is bad.
      [this.config = const ConfigMap()])
      : super._gen();

  final Map<K, V> _map;

  @override
  final ConfigMap config;

  /// A constant map is always flushed, by definition.
  @override
  bool get isFlushed => true;

  /// Nothing happens when you flush a constant map, by definition.
  @override
  IMapConst<K, V> get flush => this;

  @override
  int get _counter => 0;

  @override
  M<K, V> get _m => MFlat<K, V>.unsafe(_map);

  /// Hash codes must be the same for objects that are equal to each other
  /// according to operator ==.
  @override
  int? get _hashCode {
    // When comparing by identity, == compares the collection objects themselves.
    return isDeepEquals
        ? hash2(const MapEquality<dynamic, dynamic>().hash(_map), config.hashCode)
        : identityHashCode(this);
  }

  @override
  set _hashCode(int? value) {}

  @override
  Map<Object, Object?>? get _cache => null;

  @override
  set _cache(Map<Object, Object?>? value) {}

  @override
  bool same(IMap<K, V>? other) =>
      (other != null) &&
      (((other is IMapConst) && identical(_map, (other as IMapConst)._map)) ||
          (((other is IMapEmpty) && _map.isEmpty))) &&
      (config == other.config);
}

@immutable
class IMapImpl<K, V> // ignore: must_be_immutable
    extends IMap<K, V> {
  //
  /// The map configuration ([ConfigMap]).
  @override
  final ConfigMap config;

  @override
  late M<K, V> _m;

  @override
  int _counter = 0;

  @override
  // HashCode cache. Must be null if hashCode is not cached.
  // ignore: use_late_for_private_fields_and_variables
  int? _hashCode;

  @override
  // ignore: use_late_for_private_fields_and_variables
  Map<Object, Object?>? _cache;

  /// Flushes the map, if necessary. Chainable method.
  /// If the map is already flushed, doesn't do anything.
  @override
  IMap<K, V> get flush {
    if (!isFlushed) {
      // Flushes the original _m because maybe it's used elsewhere.
      // Or maybe it was flushed already, and we can use it as is.
      _m = MFlat<K, V>.unsafe(_m.getFlushed(config));
      _counter = 0;
    }
    return this;
  }

  IMapImpl.unsafe(Map<K, V>? map, {required this.config})
      : _m = (map == null) ? MFlat.empty<K, V>() : MFlat<K, V>.unsafe(map),
        super._gen() {
    if (ImmutableCollection.disallowUnsafeConstructors)
      throw UnsupportedError("IMap.unsafe is disallowed.");
  }

  /// **Unsafe**. Note: Does not sort.
  IMapImpl._unsafe(this._m, {required this.config}) : super._gen();

  /// **Unsafe**.
  IMapImpl._unsafeFromMap(Map<K, V> map, {required this.config})
      : _m = MFlat<K, V>.unsafe(map),
        super._gen();

  /// Returns an empty [IMap], with the given configuration. If a
  /// configuration is not provided, it will use the default configuration.
  ///
  /// Note: If you want to create an empty immutable collection of the same
  /// type and same configuration as a source collection, simply call [clear]
  /// in the source collection.
  static IMapImpl<K, V> empty<K, V>([ConfigMap? config]) =>
      IMapImpl._unsafe(MFlat.empty<K, V>(), config: config ?? IMap.defaultConfig);

  /// **Unsafe**. Note: Does not sort, so the map should already respect config.
  IMapImpl._(Map<K, V> map, {required this.config})
      : _m = MFlat<K, V>.unsafe(map),
        super._gen();
}

/// An **immutable**, **unordered** map.
@immutable
abstract class IMap<K, V> // ignore: must_be_immutable
    extends ImmutableCollection<IMap<K, V>> {
  //
  ConfigMap get config;

  M<K, V> get _m;

  set _m(M<K, V> value) {}

  int get _counter;

  set _counter(int value) {}

  int? get _hashCode;

  set _hashCode(int? value);

  Map<Object, Object?>? get _cache;

  set _cache(Map<Object, Object?>? value);

  /// Returns a cached value derived from this map, computing it on first access.
  ///
  /// Since [IMap] is immutable, any value derived from its contents is stable and
  /// can be safely cached. Use a [CacheKey] to define the computation and retrieve
  /// the cached result.
  ///
  /// The [CacheKey] should be a `static final` or top-level variable so that the
  /// same object is reused across calls. Creating a new [CacheKey] on each call
  /// defeats caching.
  ///
  /// Example:
  ///
  /// ```dart
  /// class SettingsState {
  ///   final IMap<String, Setting> settings;
  ///
  ///   static final _byCategory = CacheKey<IMap<String, Setting>, Map<Category, List<Setting>>>(
  ///     (map) {
  ///       final result = <Category, List<Setting>>{};
  ///       for (var entry in map.entries) {
  ///         (result[entry.value.category] ??= []).add(entry.value);
  ///       }
  ///       return result;
  ///     },
  ///   );
  ///
  ///   List<Setting> findByCategory(Category cat) => settings.cached(_byCategory)[cat] ?? [];
  /// }
  /// ```
  ///
  /// Note: Caching is supported only in regular [IMap] instances. Constant maps
  /// created with `const IMap.empty()` or `const IMapConst(...)` will compute
  /// the value each time without caching, since they cannot hold mutable state.
  ///
  R cached<R>(CacheKey<IMap<K, V>, R> key) {
    _cache ??= {};
    final cache = _cache;
    if (cache == null) return key.computeFrom(this);
    if (cache.containsKey(key)) return cache[key] as R;
    final result = key.computeFrom(this);
    cache[key] = result;
    return result;
  }

  @override
  int get hashCode {
    if (_hashCode != null) return _hashCode!;

    final hashCode = isDeepEquals //
        ? hash2((flush._m as MFlat<K, V>).deepMapHashcode(), config.hashCode)
        : identityHashCode(this);

    if (config.cacheHashCode) _hashCode = hashCode;

    return hashCode;
  }

  /// Create an [IMap] from a [Map].
  factory IMap([Map<K, V>? map]) => //
      IMap.withConfig(map, defaultConfig);

  /// Create an empty [IMap].
  /// Use it with const: `const IMap.empty()` (It's always an [IMapEmpty]).
  @literal
  const factory IMap.empty() = IMapEmpty<K, V>._;

  const IMap._gen();

  /// Create an [IMap] from a [Map] and a [ConfigMap].
  factory IMap.withConfig(
    Map<K, V>? map,
    ConfigMap config,
  ) {
    return (map == null || map.isEmpty)
        ? IMapImpl.empty<K, V>(config)
        : IMapImpl<K, V>._unsafe(MFlat<K, V>(map, config: config), config: config);
  }

  /// Creates a new map with the given [config].
  ///
  /// To copy the config from another [IMap]:
  ///
  /// ```dart
  /// map = map.withConfig(other.config)
  /// ```
  ///
  /// To change the current config:
  ///
  /// ```dart
  /// map = map.withConfig(map.config.copyWith(isDeepEquals: isDeepEquals))
  /// ```
  ///
  /// See also: [withIdentityEquals] and [withDeepEquals].
  ///
  @useResult
  IMap<K, V> withConfig(ConfigMap config) {
    if (config == this.config)
      return this;
    else {
      // If the new config is not sorted it can use sorted or not sorted.
      // If the new config is sorted it can only use sorted.
      if (!config.sort || this.config.sort)
        return IMap._unsafe(_m, config: config);
      //
      // If the new config is sorted and the previous is not, it must sort.
      else
        return IMap._unsafe(MFlat.from(_m, config: config), config: config);
    }
  }

  /// Returns a new map with the contents of the present [IMap],
  /// but the config of [other].
  @useResult
  IMap<K, V> withConfigFrom(IMap<K, V> other) => withConfig(other.config);

  /// Create an [IMap] from an [Iterable] of [MapEntry].
  /// If multiple [entries] have the same [key],
  /// later occurrences overwrite the earlier ones.
  ///
  factory IMap.fromEntries(Iterable<MapEntry<K, V>> entries, {ConfigMap? config}) {
    config ??= defaultConfig;
    final Map<K, V> map = ListMap.fromEntries(
      entries,
      sort: config.sort,
    );
    return IMapImpl._(map, config: config);
  }

  /// Create an [IMap] from the given [keys].
  /// The [values] will be the result of applying [valueMapper] to the [keys].
  /// If a [key] repeats, later occurrences overwrite the earlier ones.
  ///
  /// ```dart
  /// // Results in {"Jim": 3, "David": 5}
  /// IMap<String, int> imap = IMap.fromKeys(
  ///     ["Jim", "David"], (String name) => name.length);
  /// ```
  factory IMap.fromKeys({
    required Iterable<K> keys,
    required V Function(K) valueMapper,
    ConfigMap? config,
  }) {
    config ??= defaultConfig;

    final Map<K, V> map = ListMap.fromEntries(
      keys.map((key) => MapEntry(key, valueMapper(key))),
      sort: config.sort,
    );

    return IMapImpl._(map, config: config);
  }

  /// Create an [IMap] from the given [values].
  /// The [keys] will be the result of applying [keyMapper] to the [values].
  /// If a [key] repeats, later occurrences overwrite the earlier ones.
  ///
  /// ```dart
  /// // Results in {3: "Jim", 5: "David"}
  /// IMap<int, String> imap = IMap.fromValues(
  ///     (String name) => name.length, ["Jim", "David"]);
  /// ```
  factory IMap.fromValues({
    required K Function(V) keyMapper,
    required Iterable<V> values,
    ConfigMap? config,
  }) {
    config ??= defaultConfig;

    final Map<K, V> map = ListMap.fromEntries(
      values.map((value) => MapEntry(keyMapper(value), value)),
      sort: config.sort,
    );

    return IMapImpl._(map, config: config);
  }

  /// Creates an IMap instance in which the [keys] and [values] are computed
  /// from the [iterable].
  ///
  /// For each element of the [iterable] it computes a key/value pair,
  /// by applying [keyMapper] and [valueMapper] respectively.
  ///
  /// The example below creates a new [Map] from a [List]. The keys of `map` are
  /// `list` values converted to strings, and the values of the `map` are the
  /// squares of the `list` values:
  ///
  /// ```dart
  /// List<int> list = [1, 2, 3];
  /// IMap<String, int> map = IMap.fromIterable(
  ///   list,
  ///   keyMapper: (item) => item.toString(),
  ///   valueMapper: (item) => item * item),
  /// );
  /// // The code above will yield:
  /// // {
  /// //   "1": 1,
  /// //   "2": 4,
  /// //   "3": 9,
  /// // }
  /// ```
  ///
  /// If no values are specified for [keyMapper] and [valueMapper],
  /// the default is the identity function.
  ///
  /// The keys computed by the source [iterable] do not need to be unique. The
  /// last occurrence of a key will simply overwrite any previous value.
  ///
  /// See also: [IMap.fromIterables]
  ///
  @useResult
  static IMap<K, V> fromIterable<K, V, I>(
    Iterable<I> iterable, {
    K Function(I)? keyMapper,
    V Function(I)? valueMapper,
    ConfigMap? config,
  }) {
    config ??= defaultConfig;
    keyMapper ??= (I i) => i as K;
    valueMapper ??= (I i) => i as V;

    final Map<K, V> map = ListMap.fromEntries(
      iterable.map(
        (item) => MapEntry(keyMapper!(item), valueMapper!(item)),
      ),
      sort: config.sort,
    );

    return IMapImpl._(map, config: config);
  }

  /// Creates an IMap instance associating the given [keys] to [values].
  ///
  /// This constructor iterates over [keys] and [values] and maps each element of
  /// [keys] to the corresponding element of [values].
  ///
  ///     List<String> letters = ['b', 'c'];
  ///     List<String> words = ['bad', 'cat'];
  ///     IMap<String, String> map = IMap.fromIterables(letters, words);
  ///     map['b'] + map['c'];  // badcat
  ///
  /// If [keys] contains the same object multiple times, the last occurrence
  /// overwrites the previous value.
  ///
  /// The two [Iterable]s must have the same length.
  ///
  /// See also: [fromIterable]
  ///
  factory IMap.fromIterables(Iterable<K> keys, Iterable<V> values, {ConfigMap? config}) {
    final Map<K, V> map = ListMap.fromIterables(keys, values, sort: (config ?? defaultConfig).sort);
    return IMapImpl._(map, config: config ?? defaultConfig);
  }

  /// **Unsafe constructor**. Use this at your own peril.
  ///
  /// This constructor is fast, since it makes no defensive copies of the map.
  /// However, you should only use this with a new map you've created yourself,
  /// when you are sure no external copies exist. If the original map is modified,
  /// it will break the [IMap] and any other derived maps in unpredictable ways.
  ///
  /// Also, if [config] is [ConfigMap.sort] `true`, it assumes you will pass it a
  /// sorted mao. It will not sort the map for you. In this case, if [map] is not
  /// sorted, it will break the [IMap] and any other derived sets in unpredictable
  /// ways.
  ///
  factory IMap.unsafe(Map<K, V>? map, {required ConfigMap config}) =>
      IMapImpl.unsafe(map, config: config);

  /// If [Map] is `null`, return `null`.
  ///
  /// Otherwise, create an [IMap] from the [Map].
  ///
  /// This static factory is useful for implementing a `copyWith` method
  /// that accepts maps. For example:
  ///
  /// ```dart
  /// IMap<Id, String> studentsPerId;
  ///
  /// Students copyWith({Map<Id, String>? studentsPerId}) =>
  ///   Students(studentsPerId: IMap.orNull(studentsPerId) ?? this.studentsPerId);
  /// ```
  ///
  /// Of course, if your `copyWith` accepts an [IMap], this is not necessary:
  ///
  /// ```dart
  /// IMap<Id, String> studentsPerId;
  ///
  /// Students copyWith({IMap<Id, String>? studentsPerId}) =>
  ///   Students(studentsPerId: studentsPerId ?? this.studentsPerId);
  /// ```
  ///
  @useResult
  static IMap<K, V>? orNull<K, V>(
    Map<K, V>? map, [
    ConfigMap? config,
  ]) =>
      (map == null) ? null : IMap.withConfig(map, config ?? defaultConfig);

  /// Converts from JSon. Json serialization support for json_serializable with @JsonSerializable.
  ///
  /// JSON keys are always strings. The [fromJsonK] function gets the JSON key string, which
  /// works for enums, [DateTime], [BigInt], [Uri], and custom types (with a `fromJson` or a
  /// `JsonConverter`). The exception is when [K] is [bool], [int], [double] or [num]: since
  /// json_serializable expects these to be already parsed, [fromJsonK] gets the parsed value
  /// (and, if that fails, the JSON key string).
  factory IMap.fromJson(
    Map<String, Object?> json,
    K Function(Object?) fromJsonK,
    V Function(Object?) fromJsonV,
  ) =>
      json
          .map<K, V>((key, value) => MapEntry(_keyFromJson<K>(key, fromJsonK), fromJsonV(value)))
          .lockUnsafe;

  /// Converts to JSon. Json serialization support for json_serializable with @JsonSerializable.
  ///
  /// JSON keys are always strings. The value returned by [toJsonK] is converted to a string,
  /// which is supported for strings, [num], [bool], [DateTime], [BigInt], [Uri], enums, and
  /// objects with a `toJson` method that returns one of these.
  Object toJson(Object? Function(K) toJsonK, Object? Function(V) toJsonV) =>
      unlock.map((key, value) => MapEntry(_keyToJson(toJsonK(key)), toJsonV(value)));

  /// See also: [ImmutableCollection], [ImmutableCollection.lockConfig],
  /// [ImmutableCollection.isConfigLocked],[flushFactor], [defaultConfig]
  static void resetAllConfigurations() {
    if (ImmutableCollection.isConfigLocked)
      throw StateError("Can't change the configuration of immutable collections.");
    IMap.flushFactor = _defaultFlushFactor;
    IMap.defaultConfig = const ConfigMap();
  }

  /// Global configuration that specifies if, by default, the [IMap]s
  /// use equality or identity for their [operator ==].
  /// By default `isDeepEquals: true` (maps are compared by equality),
  /// and `sortKeys: true` and `sortValues: true` (certain map outputs are sorted).
  static ConfigMap get defaultConfig => _defaultConfig;

  /// Indicates the number of operations an [IMap] may perform
  /// before it is eligible for auto-flush. Must be larger than `0`.
  static int get flushFactor => _flushFactor;

  /// See also: [ConfigList], [ImmutableCollection], [resetAllConfigurations]
  static set defaultConfig(ConfigMap config) {
    if (_defaultConfig == config) return;
    if (ImmutableCollection.isConfigLocked)
      throw StateError("Can't change the configuration of immutable collections.");
    _defaultConfig = config;
  }

  /// See also: [ImmutableCollection]
  static set flushFactor(int value) {
    if (_flushFactor == value) return;
    if (ImmutableCollection.isConfigLocked)
      throw StateError("Can't change the configuration of immutable collections.");
    if (value > 0)
      _flushFactor = value;
    else
      throw StateError("flushFactor can't be $value.");
  }

  static ConfigMap _defaultConfig = const ConfigMap();

  static const _defaultFlushFactor = 50;

  static int _flushFactor = _defaultFlushFactor;

  /// ## Auto-flush
  ///
  /// Keeps a counter variable which starts at `0` and is incremented each
  /// time collection methods are used. As soon as counter reaches the
  /// refresh-factor, the collection is flushed and `counter` returns to `0`.
  ///
  /// Note: [_count] is called in all methods that change, and some that read.
  /// It's not called in methods which create new [ILists] or flush the list.
  void _count() {
    if (!ImmutableCollection.autoFlush) return;

    if (isFlushed) {
      _counter = 0;
    } else {
      _counter++;
      if (_counter >= _flushFactor) {
        flush;
        _counter = 0;
      }
    }
  }

  /// **Unsafe**. Note: Does not sort.
  factory IMap._unsafe(M<K, V> _m, {required ConfigMap config}) =>
      IMapImpl._unsafe(_m, config: config);

  /// **Unsafe**.
  factory IMap._unsafeFromMap(Map<K, V> map, {required ConfigMap config}) =>
      IMapImpl._unsafeFromMap(map, config: config);

  /// Creates a map with `identityEquals` (compares the internals by `identity`).
  @useResult
  IMap<K, V> get withIdentityEquals =>
      config.isDeepEquals ? IMap._unsafe(_m, config: config.copyWith(isDeepEquals: false)) : this;

  /// Creates a map with `deepEquals` (compares all map entries by equality).
  @useResult
  IMap<K, V> get withDeepEquals =>
      config.isDeepEquals ? this : IMap._unsafe(_m, config: config.copyWith(isDeepEquals: true));

  /// See also: [ConfigList]
  bool get isDeepEquals => config.isDeepEquals;

  /// See also: [ConfigList]
  bool get isIdentityEquals => !config.isDeepEquals;

  /// Returns an [Iterable] of the map entries of type [MapEntry].
  Iterable<MapEntry<K, V>> get entries => _m.entries;

  /// Return the [MapEntry] for the given [key].
  /// For key/value pairs that don't exist, it will return `MapEntry(key, null);`.
  MapEntry<K, V?> entry(K key) => MapEntry(key, _m[key]);

  /// Return the [MapEntry] for the given [key].
  /// For key/value pairs that don't exist, it will return null.
  /// Note: If [V] is nullable, the value of the returned entry may be null.
  MapEntry<K, V>? entryOrNull(K key) => _m.containsKey(key) ? MapEntry(key, _m[key] as V) : null;

  /// Returns an [Iterable] of the map entries of type [Entry]. Contrary to
  /// [MapEntry], [Entry] is comparable and implements equals (`==`) and [hashcode] by
  /// using its key and value.
  Iterable<Entry<K, V>> get comparableEntries => _m.entries.map((e) => e.asComparableEntry);

  /// Returns an [Iterable] of the map keys.
  Iterable<K> get keys {
    return _m.keys;
  }

  /// Returns an [Iterable] of the map values, in the same order as the keys.
  /// If you need to sort the values, please use [toValueIList].
  Iterable<V> get values {
    return _m.values;
  }

  /// Returns an [IList] of the map entries.
  ///
  /// Optionally, you may provide a [config] for the list.
  ///
  /// The list will be sorted if the map's [sort] configuration is `true`,
  /// or if you explicitly provide a [compare] method.
  ///
  IList<MapEntry<K, V>> toEntryIList({
    int Function(MapEntry<K, V>? a, MapEntry<K, V>? b)? compare,
    ConfigList? config,
  }) {
    var result = IList<MapEntry<K, V>>.withConfig(entries, config ?? IList.defaultConfig);
    if (compare != null || this.config.sort) result = result.sort(compare);
    return result;
  }

  /// Returns an [IList] of the map keys.
  ///
  /// Optionally, you may provide a [config] for the list.
  ///
  /// The list will be sorted if the map's [sort] configuration is `true`,
  /// or if you explicitly provide a [compare] method.
  ///
  IList<K> toKeyIList({
    int Function(K? a, K? b)? compare,
    ConfigList? config,
  }) {
    var result = IList.withConfig(keys, config ?? IList.defaultConfig);
    if (compare != null || this.config.sort) result = result.sort(compare);
    return result;
  }

  /// Returns an [IList] of the map values.
  ///
  /// Optionally, you may provide a [config] for the list.
  ///
  /// If [sort] is true, then the list will be sorted with [compare], if
  /// provided, or with [compareObject] if not provided. If [sort] is
  /// false, [compare] will be ignored.
  ///
  IList<V> toValueIList({
    bool sort = false,
    int Function(V a, V b)? compare,
    ConfigList? config,
  }) {
    assert(compare == null || sort == true);

    var result = IList.withConfig(values, config ?? IList.defaultConfig);
    if (sort) result = result.sort(compare ?? compareObject);
    return result;
  }

  /// Returns an [ISet] of the map entries.
  /// Optionally, you may provide a [config] for the set.
  ISet<MapEntry<K, V>> toEntryISet({
    ConfigSet? config,
  }) =>
      ISet.withConfig(entries, config ?? ISet.defaultConfig);

  /// Returns an [ISet] of the map keys.
  /// Optionally, you may provide a [config] for the set.
  ISet<K> toKeyISet({
    ConfigSet? config,
  }) {
    return ISet.withConfig(keys, config ?? ISet.defaultConfig);
  }

  /// Returns an [ISet] of the map values.
  /// Optionally, you may provide a [config] for the set.
  ISet<V> toValueISet({
    ConfigSet? config,
  }) {
    return ISet.withConfig(values, config ?? ISet.defaultConfig);
  }

  /// Returns a [List] of the map entries.
  ///
  /// The list will be sorted if the map's [sort] configuration is `true`,
  /// or if you explicitly provide a [compare] method.
  ///
  List<MapEntry<K, V>> toEntryList({int Function(MapEntry<K, V> a, MapEntry<K, V> b)? compare}) {
    final result = List<MapEntry<K, V>>.of(entries);
    if (compare != null || config.sort) result.sort(compare ?? compareObject);
    return result;
  }

  /// Returns a [List] of the map keys.
  ///
  /// The list will be sorted if the map's [sort] configuration is `true`,
  /// or if you explicitly provide a [compare] method.
  ///
  List<K> toKeyList({int Function(K a, K b)? compare}) {
    final result = List.of(keys);
    if (compare != null || config.sort) result.sort(compare);
    return result;
  }

  /// Returns a [List] of the map values.
  ///
  /// If [sort] is true, then the list will be sorted with [compare], if
  /// provided, or with [compareObject] if not provided. If [sort] is
  /// false, [compare] will be ignored.
  ///
  List<V> toValueList({
    bool sort = false,
    int Function(V a, V b)? compare,
  }) {
    assert(compare == null || sort == true);

    final result = List.of(values);
    if (sort) result.sort(compare ?? compareObject);
    return result;
  }

  /// Returns a [Set] of the map entries.
  /// The set will be sorted if the map's [sort] configuration is `true`,
  /// or if you explicitly provide a [compare] method.
  Set<MapEntry<K, V>> toEntrySet({int Function(MapEntry<K, V> a, MapEntry<K, V> b)? compare}) {
    if (compare == null) {
      return Set<MapEntry<K, V>>.of(entries);
    } else {
      return toEntryList(compare: compare).toSet();
    }
  }

  /// Returns a [Set] of the map keys.
  /// The set will be sorted if the map's [sort] configuration is `true`,
  /// or if you explicitly provide a [compare] method.
  ///
  Set<K> toKeySet({int Function(K a, K b)? compare}) {
    if (compare == null) {
      return Set<K>.of(keys);
    } else {
      return toKeyList(compare: compare).toSet();
    }
  }

  /// Returns a [Set] of the map values.
  /// The set will be sorted if you explicitly provide a [compare] method.
  /// Otherwise, it will have the same order as [values].
  ///
  Set<V> toValueSet({int Function(V a, V b)? compare}) {
    return toValueList(sort: compare != null, compare: compare).toSet();
  }

  /// Returns a new `Iterator` that allows iterating the entries of the [IMap].
  ///
  /// 1. If the map's [config] has [ConfigMap.sort] `true` (the default),
  /// it will iterate in the natural order of entries. In other words, if the
  /// keys/values are [Comparable], they will be sorted first by
  /// `keyA.compareTo(keyB)` and then by `valueA.compareTo(valueB)`.
  ///
  /// 2. If the map's [config] has [ConfigMap.sort] `false`, or if the
  /// keys/values are not [Comparable], the iterator order is by insertion order.
  ///
  Iterator<MapEntry<K, V>> get iterator => _m.iterator;

  /// Unlocks the map, returning a regular (mutable, ordered) [Map] of type
  /// [LinkedHashMap]. This map is "safe", in the sense that is independent from
  /// the original [IMap].
  Map<K, V> get unlock => _m.unlock;

  /// Unlocks the map, returning a regular, *mutable, ordered, sorted*, [Map]
  /// of type [LinkedHashMap]. This map is "safe", in the sense that is
  /// independent from the original [IMap].
  ///
  /// The map is sorted even if the map's [ConfigMap.sort] configuration is `false`.
  Map<K, V> get unlockSorted =>
      <K, V>{}..addEntries(List<MapEntry<K, V>>.of(entries)..sort(compareObject));

  /// Unlocks the map, returning a safe, unmodifiable (immutable) [Map] view.
  /// The word "view" means the set is backed by the original [IMap].
  ///
  /// Using this is very fast, since it makes no copies of the [IMap] entries.
  /// However, if you try to use methods that modify the map, like [add],
  /// it will throw an [UnsupportedError].
  /// It is also very fast to lock this map back into an [IMap].
  ///
  /// See also: [UnmodifiableMapFromIMap]
  Map<K, V> get unlockView => UnmodifiableMapFromIMap(this);

  /// Unlocks the map, returning a safe, modifiable (mutable) [Map].
  ///
  /// Using this is very fast at first, since it makes no copies of the [IMap]
  /// entries. However, if and only if you use a method that mutates the map,
  /// like [add], it will unlock internally (make a copy of all [IMap] entries).
  /// This is transparent to you, and will happen at most only once. In other
  /// words, it will unlock the [IMap], lazily, only if necessary.
  /// If you never mutate the map, it will be very fast to lock this map
  /// back into an [IMap].
  ///
  /// See also: [ModifiableMapFromIMap]
  Map<K, V> get unlockLazy => ModifiableMapFromIMap(this);

  /// Returns `true` if there are no elements in this collection.
  @override
  bool get isEmpty => _m.isEmpty;

  /// Returns `true` if there is at least one element in this collection.
  @override
  bool get isNotEmpty => !isEmpty;

  /// - If [isDeepEquals] configuration is `true`:
  /// Will return `true` only if the map entries are equal (not necessarily in
  /// the same order), and the map configurations are equal. This may be slow
  /// for very large maps, since it compares each entry, one by one.
  ///
  /// - If [isDeepEquals] configuration is `false`:
  /// Will return `true` only if the maps are the same object, as in
  /// `identical(map1, map2)`. This will be fast even for very large maps,
  /// since it doesn't compare each entry.
  ///
  /// Note: To check if two maps share the same internal state, use [same].
  ///
  @override
  bool operator ==(Object other) => (other is IMap) && isDeepEquals
      ? equalItemsAndConfig(other)
      // Compares the IMap objects themselves (not their internals, which change when flushed).
      : identical(this, other);

  /// Will return `true` only if the [IMap] entries are equal to the entries in
  /// the [Iterable]. Order is irrelevant. This may be slow for very large maps,
  /// since it compares each entry, one by one. To compare with a map, use
  /// method [equalItemsToMap] or [equalItemsToIMap].
  @override
  bool equalItems(covariant Iterable<MapEntry> other) {
    return (flush._m as MFlat<K, V>).deepMapEqualsToIterable(other);
  }

  /// Will return `true` only if the two maps have the same number of entries, and
  /// if the entries of the two maps are pairwise equal on both key and value.
  bool equalItemsToMap(Map other) => const MapEquality<dynamic, dynamic>()
      .equals(UnmodifiableMapFromIMap<dynamic, dynamic>(this), other);

  /// Will return `true` only if the two maps have the same number of entries, and
  /// if the entries of the two maps are pairwise equal on both key and value.
  bool equalItemsToIMap(IMap other) {
    if (_isUnequalByHashCode(other)) return false;

    return (flush._m as MFlat).deepMapEquals(other.flush._m as MFlat);
  }

  /// Will return `true` only if the list items are equal, and the map configurations are equal.
  /// This may be slow for very large maps, since it compares each item, one by one.
  @override
  bool equalItemsAndConfig(IMap other) {
    if (identical(this, other)) return true;

    // Objects with different hashCodes are not equal.
    if (_isUnequalByHashCode(other)) return false;

    return config == other.config &&
        (identical(_m, other._m) || (flush._m as MFlat).deepMapEquals(other.flush._m as MFlat));
  }

  /// Return `true` if the cached [hashCode]s proves the collections are **NOT** equal.
  ///
  /// **Explanation**: Objects with different [hashCode]s are not equal. However,
  /// if the hashCodes are the same, then nothing can be said about the equality.
  ///
  /// Note: We use the **CACHED** hashCodes. If any of the hashCodes is `null` it
  /// means we don't have this information yet, and we don't calculate it.
  bool _isUnequalByHashCode(IMap other) {
    // The hashCode also depends on the config. When comparing by identity,
    // it depends on the collection object's identity, not its contents.
    // Only use hashes to compare items when both collections use deep
    // equality with the same config.
    if (!isDeepEquals || config != other.config) return false;

    final hashCode1 = _hashCode;
    if (hashCode1 == null) return false;

    final hashCode2 = other._hashCode;
    return hashCode2 != null && hashCode1 != hashCode2;
  }

  /// Will return `true` if the maps internals are the same instances
  /// (comparing by identity). This will be fast even for very large maps,
  /// since it doesn't compare each entry.
  ///
  /// It can also return `true` under some other situations where it's very
  /// cheap to determine that the maps are equal even if the maps internals
  /// are NOT the same.
  ///
  /// Note: This is not the same as `identical(map1, map2)` since it doesn't
  /// compare the maps themselves, but their internal state. Comparing the
  /// internal state is better, because it will return `true` more often.
  ///
  /// Note: The internal state changes when a collection is flushed. So, if only
  /// one of two collections that share the same internal state is flushed, they
  /// will no longer be the same.
  @override
  bool same(IMap<K, V> other) => identical(_m, other._m) && (config == other.config);

  /// Whether this map is already flushed or not.
  @override
  bool get isFlushed => _m is MFlat;

  /// Returns a new map containing the current map plus the given key:value.
  /// (if necessary, the given key:value pair will override the current).
  @useResult
  IMap<K, V> add(K key, V value) {
    IMap<K, V> result;
    result = config.sort
        ? IMap._unsafe(
            MFlat.fromEntries(_m.entries.followedBy([MapEntry(key, value)]), config: config),
            config: config)
        : IMap<K, V>._unsafe(_m.add(key: key, value: value), config: config);

    // A map created with `add` has a larger counter than its source map.
    // This improves the order in which maps are flushed.
    // If the outer map is used, it will be flushed before the source map.
    // If the source map is not used directly, it will not flush unnecessarily,
    // and also may be garbage collected.
    result._counter = _counter;
    result._count();

    return result;
  }

  /// Returns a new map containing the current map plus the given key:value.
  /// (if necessary, the given entry will override the current one).
  @useResult
  IMap<K, V> addEntry(MapEntry<K, V> entry) => add(entry.key, entry.value);

  /// Returns a new map containing the current map plus the ones in the
  /// given [imap].
  ///
  /// Note: [imap] entries that already exist in the original map will be overwritten
  /// with new values.
  ///
  /// - If [keepOrder] is `false` (the default), those entries that already exist
  /// will be replaced at the end of the new map.
  /// - If [keepOrder] is `true`, the entries which already exist will be replaced
  /// at their current position.
  ///
  /// Note: [keepOrder] only makes sense if your map is **NOT** ordered, that is
  /// `ConfigMap.sort == false`.
  @useResult
  IMap<K, V> addAll(IMap<K, V> imap, {bool keepOrder = false}) {
    IMap<K, V> result;
    result = config.sort
        ? IMap._unsafe(MFlat.fromEntries(_m.entries.followedBy(imap.entries), config: config),
            config: config)
        : IMap<K, V>._unsafe(_m.addAll(imap, keepOrder: keepOrder), config: config);

    // A map created with `addAll` has a larger counter than both its source
    // maps. This improves the order in which maps are flushed.
    // If the outer map is used, it will be flushed before the source maps.
    // If the source maps are not used directly, they will not flush
    // unnecessarily, and also may be garbage collected.
    result._counter = max(_counter, imap._counter);
    result._count();

    return result;
  }

  /// Returns a new map containing the current map plus the given [map] entries.
  /// Note: [map] entries that already exist in the original map will be overwritten
  /// with new values, in place (keeping order).
  @useResult
  IMap<K, V> addMap(Map<K, V> map) {
    final IMap<K, V> result = config.sort
        ? IMap._unsafe(MFlat.fromEntries(_m.entries.followedBy(map.entries), config: config),
            config: config)
        : IMap<K, V>._unsafe(_m.addMap(map), config: config);

    result._counter = _counter;
    result._count();

    return result;
  }

  /// Returns a new map containing the current map plus the given [entries].
  /// Note: [entries] that already exist in the original map will overwrite
  /// those of the original map, in place (keeping order).
  @useResult
  IMap<K, V> addEntries(Iterable<MapEntry<K, V>> entries) {
    IMap<K, V> result;
    result = config.sort
        ? IMap._unsafe(MFlat.fromEntries(_m.entries.followedBy(entries), config: config),
            config: config)
        : IMap<K, V>._unsafe(_m.addEntries(entries), config: config);

    result._counter = _counter;
    result._count();

    return result;
  }

  /// Returns a new map containing the current map minus the given key and its
  /// value. However, if the current map doesn't contain the key, it will
  /// return the current map (same instance).
  @useResult
  IMap<K, V> remove(K key) {
    // Note: Reads `_m` only once, since const maps create a new `_m` each time.
    final M<K, V> m = _m;
    final M<K, V> result = m.remove(key);
    return identical(result, m) ? this : IMap<K, V>._unsafe(result, config: config);
  }

  /// Returns a new map containing the current map minus the entries that
  /// satisfy the given [predicate]. However, if nothing is removed, it will
  /// return the current map (same instance).
  @useResult
  IMap<K, V> removeWhere(bool Function(K key, V value) predicate) {
    final M<K, V> m = _m;
    final M<K, V> result = m.removeWhere(predicate);
    return identical(result, m) ? this : IMap<K, V>._unsafe(result, config: config);
  }

  /// Returns the value for the given [key] or null if [key] is not in the map.
  V? operator [](K k) {
    _count();
    return _m[k];
  }

  /// Returns the value for the given [key] or null if [key] is not in the map.
  V? get(K k) {
    _count();
    return _m[k];
  }

  /// Checks whether any key-value pair of this map satisfies [test].
  bool any(bool Function(K key, V value) test) => _m.any(test);

  /// Provides a **view** of this map as having [RK] keys and [RV] instances,
  /// if necessary.
  ///
  /// If this map is already an `IMap<RK, RV>`, it is returned unchanged.
  ///
  /// If this map contains only keys of type [RK] and values of type [RV],
  /// all read operations will work correctly.
  /// If any operation exposes a non-[RK] key or non-[RV] value,
  /// the operation will throw instead.
  ///
  /// Entries added to the map must be valid for both an `IMap<K, V>` and an
  /// `IMap<RK, RV>`.
  @useResult
  IMap<RK, RV> cast<RK, RV>() {
    final Object self = this;
    if (self is IMap<RK, RV>) return self;
    return IMapImpl._(_m.cast<RK, RV>(config), config: config);
  }

  /// Checks whether any entry of this iterable satisfies [test].
  bool anyEntry(bool Function(MapEntry<K, V>) test) => _m.anyEntry(test);

  /// Checks whether every entry of this iterable satisfies [test].
  bool everyEntry(bool Function(MapEntry<K, V>) test) => _m.everyEntry(test);

  /// Returns `true` if the map contains an element equal to the [key]-[value] pair, `false`
  /// otherwise.
  bool contains(K key, V value) {
    _count();
    return _m.contains(key, value);
  }

  /// Returns `true` if the map contains the [key], `false` otherwise.
  bool containsKey(K? key) {
    _count();
    return _m.containsKey(key);
  }

  /// Returns `true` if the map contains the [value], `false` otherwise.
  bool containsValue(V? value) {
    _count();
    return _m.containsValue(value);
  }

  /// Returns `true` if the map contains the [entry], `false` otherwise.
  bool containsEntry(MapEntry<K, V> entry) => _m.contains(entry.key, entry.value);

  /// The number of objects in this list.
  int get length {
    final int length = _m.length;

    /// Optimization: Flushes the map, if free.
    if (length == 0 && _m is! MFlat) _m = MFlat.empty<K, V>();

    return length;
  }

  /// Applies the function [f] to each element.
  void forEach(void Function(K key, V value) f) {
    _m.forEach(f);
  }

  /// Returns an [IMap] with all elements that satisfy the predicate [test].
  @useResult
  IMap<K, V> where(bool Function(K key, V value) test) =>
      IMapImpl<K, V>._(_m.where(test), config: config);

  /// Returns a new map where all entries of this map are transformed by
  /// the given [mapper] function. However, if [ifRemove] is provided,
  /// the mapped value will first be tested with it and, if [ifRemove]
  /// returns true, the value will be removed from the result map.
  ///
  /// See also: [mapTo].
  ///
  @useResult
  IMap<RK, RV> map<RK, RV>(
    MapEntry<RK, RV> Function(K key, V value) mapper, {
    bool Function(RK key, RV value)? ifRemove,
    ConfigMap? config,
  }) {
    config ??= defaultConfig;
    final Map<RK, RV> map = ListMap.fromEntries(
      entries
          .map((entry) => mapper(entry.key, entry.value))
          .where((entry) => ifRemove == null || !ifRemove(entry.key, entry.value)),
      sort: config.sort,
    );

    return IMap._unsafeFromMap(map, config: config);
  }

  /// Returns a new lazy [Iterable] with elements that are created by
  /// calling `mapper` on each entry of this `IMap` in
  /// iteration order.
  ///
  /// The returned iterable is lazy, so it won't iterate the elements of
  /// this map until it is itself iterated, and then it will apply
  /// [mapper] to create one element at a time.
  /// The converted elements are not cached.
  /// Iterating multiple times over the returned [Iterable]
  /// will invoke the supplied [mapper] function once per element
  /// for on each iteration.
  ///
  /// Note: While [map] returns a new `IMap`, [mapTo] returns an `Iterable`
  /// of elements created by combining the entries keys and values.
  ///
  Iterable<T> mapTo<T>(T Function(K key, V value) mapper) =>
      entries.map((MapEntry<K, V> entry) => mapper(entry.key, entry.value));

  /// Returns a string representation of (some of) the elements of `this`.
  ///
  /// Use either the [prettyPrint] or the [ImmutableCollection.prettyPrint] parameters to get a
  /// prettier print.
  ///
  /// See also: [ImmutableCollection]
  @override
  String toString([bool? prettyPrint]) {
    if ((prettyPrint ?? ImmutableCollection.prettyPrint)) {
      final int length = _m.length;
      if (length == 0) {
        return "{}";
      } else if (length == 1) {
        final entry = entries.single;
        return "{${entry.key}: ${entry.value}}";
      } else {
        final Iterable<MapEntry<K, V>> sortedEntries = config.sort
            ? (entries.toList()..sort((e1, e2) => e1.key.compareObjectTo(e2.key)))
            : entries;
        return "{\n   ${sortedEntries.map((entry) => entry.print(prettyPrint)).join(",\n   ")}\n}";
      }
    } else {
      final Iterable<MapEntry<K, V>> sortedEntries = config.sort
          ? (entries.toList()..sort((e1, e2) => e1.key.compareObjectTo(e2.key)))
          : entries;
      return "{${sortedEntries.map((entry) => entry.print(prettyPrint)).join(", ")}}";
    }
  }

  /// Returns an empty map with the same configuration.
  @useResult
  IMap<K, V> clear() => IMapImpl.empty<K, V>(config);

  /// Add a key-value pair to the map, but only if the key is NOT already
  /// present in the map.
  ///
  /// If the [key] is already present, the map remains unchanged and the
  /// existing value is saved in the mutable [previousValue], if provided.
  ///
  /// If the [key] is NOT present, the [ifAbsent] function is called to generate
  /// a new value, which is then added to the map. This new value is also saved
  /// in [previousValue], if provided.
  ///
  /// Finally, the modified map is returned.
  ///
  /// Example:
  /// ```dart
  /// var scores = IMap({"Bob": 36});
  /// Output<int> output = Output();
  ///
  /// scores = scores.putIfAbsent("Bob", () => "Bob".length, previousValue: output);
  /// print(output.value);  // 36
  ///
  /// scores = scores.putIfAbsent("Rohan", () => "Rohan".length, previousValue: output);
  /// print(output.value);  // 5
  ///
  /// scores = scores.putIfAbsent("Sophia", () => "Sophia".length, previousValue: output);
  /// print(output.value);  // 6
  ///
  /// print(scores["Bob"]);     // 36
  /// print(scores["Rohan"]);   //  5
  /// print(scores["Sophia"]);  //  6
  /// ```
  ///
  @useResult
  IMap<K, V> putIfAbsent(
    K key,
    V Function() ifAbsent, {
    Output<V>? previousValue,
  }) {
    // Is present.
    final V? value = this[key];
    if ((value != null) || containsKey(key)) {
      previousValue?.save(value);
      return this;
    }
    //
    // Is absent.
    else {
      final calculatedValue = ifAbsent();
      previousValue?.save(calculatedValue);
      final Map<K, V> map = ListMap.fromEntries(
        entries.followedBy([MapEntry(key, calculatedValue)]),
        sort: config.sort,
      );
      return IMap._unsafeFromMap(map, config: config);
    }
  }

  /// Updates the value for the provided [key].
  ///
  /// 1. If the key is present:
  ///
  /// Invokes [update] with the current value and stores the new value in the
  /// map. However, if [ifRemove] is provided, the updated value will first
  /// be tested with it and, if [ifRemove] returns true, the value will be
  /// removed from the map, instead of updated. Note: If [update] returns
  /// the same INSTANCE as the current value, the original map instance will
  /// be returned, unchanged.
  ///
  /// 2. If the key is NOT present:
  ///
  /// If [ifAbsent] is provided, calls [ifAbsent] and adds the key with the
  /// returned value to the map. If the key is not present and [ifAbsent] is
  /// not provided, return the original map instance, without modification.
  /// Note: If you want [ifAbsent] to throw an error, pass it like
  /// this: `ifAbsent: () => throw ArgumentError();`.
  ///
  /// If you want to get the original value before the update/removal,
  /// you can provide the mutable [previousValue] parameter, which is
  /// of type [Output].
  ///
  @useResult
  IMap<K, V> update(
    K key,
    V Function(V value) update, {
    bool Function(K key, V value)? ifRemove,
    V Function()? ifAbsent,
    Output<V>? previousValue,
  }) {
    // 1. If the key is present:
    if (containsKey(key)) {
      final Map<K, V> map = unlock;

      final originalValue = map[key] as V;
      final updatedValue = update(originalValue);

      previousValue?.save(originalValue);

      // 1.1 Value removed
      if (ifRemove != null && ifRemove(key, updatedValue)) {
        map.remove(key);
        return IMap._unsafeFromMap(map, config: config);
      }
      // 1.2 Value updated
      else {
        map[key] = updatedValue;

        return identical(updatedValue, originalValue)
            ? this
            : IMap._unsafeFromMap(map, config: config);
      }
    }
    //
    // 2. If the key is NOT present:
    else {
      previousValue?.save(null);

      // 2.1 IfAbsent is provided
      if (ifAbsent != null) {
        final updatedValue = ifAbsent();
        final Map<K, V> map = ListMap.fromEntries(
          entries.followedBy([MapEntry(key, updatedValue)]),
          sort: config.sort,
        );
        return IMap._unsafeFromMap(map, config: config);
      }
      //
      // 2.2 IfAbsent NOT provided
      else {
        return this;
      }
    }
  }

  /// Updates all values.
  ///
  /// Iterates over all entries in the map and updates them with the result
  /// of invoking [update].
  @useResult
  IMap<K, V> updateAll(
    V Function(K key, V value) update, {
    bool Function(K key, V value)? ifRemove,
  }) {
    final Map<K, V> map = unlock..updateAll(update);
    if (ifRemove != null) map.removeWhere(ifRemove);
    return IMap._unsafeFromMap(map, config: config);
  }
}

void _sendOwnEntriesOfM(ChainNode node, ChainItemsReceiver<Object?> receiver) =>
    (node as M<Object?, Object?>).sendOwnEntriesTo(receiver);

void _sendOwnKeysOfM(ChainNode node, ChainItemsReceiver<Object?> receiver) =>
    (node as M<Object?, Object?>).sendOwnKeysTo(receiver);

void _sendOwnValuesOfM(ChainNode node, ChainItemsReceiver<Object?> receiver) =>
    (node as M<Object?, Object?>).sendOwnValuesTo(receiver);

abstract class M<K, V> implements ChainNode {
  //

  /// The [M] class provides the default fallback methods of `Iterable`, but
  /// ideally all of its methods are implemented in all of its subclasses.
  ///
  /// Note these fallback methods need to calculate the flushed map, but
  /// because that"s immutable, we cache it.
  Map<K, V>? _flushed;

  /// Returns the flushed map (flushes it only once).
  /// **It is an error to use the flushed map outside of the [M] class.**
  Map<K, V> getFlushed(ConfigMap? config) {
    _flushed ??= _toListMap(sort: (config ?? IMap.defaultConfig).sort);
    return _flushed!;
  }

  /// Returns a regular Dart (*mutable*) Map.
  Map<K, V> get unlock =>
      _isShallow ? (<K, V>{}..addEntries(entries)) : Map<K, V>.of(_toListMap(sort: false));

  /// Whether this node has at most 2 nodes below it. Iterating such a short chain
  /// is faster than walking it to fill a [ListMap].
  bool get _isShallow {
    final M<K, V>? below1 = below;
    return (below1 == null) || (below1.below?.below == null);
  }

  /// Maps created by `add`, `addAll` and `update` are chains of nodes, each one
  /// pointing to the node [below] it. Iterating such a chain is slow, because
  /// each entry goes through the iterators of all the nodes above it. Instead,
  /// we walk down the chain only once, putting the entries in a [HashMap], and
  /// the keys in a list (filled from the end), which together form a [ListMap].
  ///
  /// Note: Unlike [IList], we can't reuse the flushed map of a node below,
  /// because it may be sorted, while the iteration order is the insertion order.
  ListMap<K, V> _toListMap({required bool sort}) {
    if (_isShallow) return ListMap.fromEntries(entries, sort: sort);

    final int length = this.length;
    if (length == 0) return ListMap<K, V>.empty();

    final Map<K, V> map = HashMap<K, V>();
    final Map<K, V> replacements = HashMap<K, V>();

    // Any key works as the initial value, since all positions are overwritten.
    final List<K> keys = List<K>.filled(length, this.keys.first);
    fillBefore(map, keys, length, replacements);

    // Repeated keys only happen if the chain was created with unsafe constructors.
    // In this case, we fall back to iterating the entries.
    if (map.length != length) return ListMap.fromEntries(entries, sort: sort);

    replacements.forEach((K key, V value) {
      if (map.containsKey(key)) map[key] = value;
    });

    if (sort) keys.sort(compareObject);
    return ListMap.unsafeFrom(map: map, list: keys);
  }

  /// Puts the entries of this map into [map], and copies its keys into [keys],
  /// in iteration order, ending right before index [end]. Returns the index
  /// where the keys start. The values of nodes created by `update` (which replace
  /// the values of nodes below them) are put into [replacements] instead, and
  /// the first one found wins, since we walk the chain from the top.
  int fillBefore(
      Map<Object?, Object?> map, List<Object?> keys, int end, Map<Object?, Object?> replacements) {
    M<K, V>? node = this;
    while (node != null) {
      end = node.fillOwnEntriesBefore(map, keys, end, replacements);
      node = node.below;
    }
    return end;
  }

  /// The node below this one, in a chain of nodes created by `add`, `addAll`
  /// and `update`. Returns `null` if there is no node below this one.
  @override
  M<K, V>? get below => null;

  /// The number of entries of this node only (not counting the nodes [below]
  /// it). By default, all the entries, which is correct for the bottom node of
  /// a chain.
  @override
  int get ownLength => length;

  /// Sends the entries of this node only (not counting the nodes [below] it)
  /// to the [receiver]. By default, all the entries, which is correct for the
  /// bottom node of a chain.
  void sendOwnEntriesTo(ChainItemsReceiver<Object?> receiver) => receiver.receiveIterable(entries);

  /// Same as [sendOwnEntriesTo], but sends the keys.
  void sendOwnKeysTo(ChainItemsReceiver<Object?> receiver) => receiver.receiveIterable(keys);

  /// Same as [sendOwnEntriesTo], but sends the values.
  void sendOwnValuesTo(ChainItemsReceiver<Object?> receiver) => receiver.receiveIterable(values);

  /// Nodes created by `update` ([MReplace]) have no entries of their own.
  /// Instead, they replace the value of an entry below them. This adds the
  /// replacement to the [replacements] map (creating it if necessary), unless
  /// it already has a replacement for the same key, which then wins, because
  /// we walk the chain from the top. Other nodes don't add anything.
  Map<Object?, Object?>? addReplacementTo(Map<Object?, Object?>? replacements) => replacements;

  /// The replacements of the nodes created by `update` ([MReplace]) in the
  /// chain, or `null` if there are none.
  Map<Object?, Object?>? get _replacements {
    Map<Object?, Object?>? replacements;
    for (M<K, V>? node = this; node != null; node = node.below) {
      replacements = node.addReplacementTo(replacements);
    }
    return replacements;
  }

  // The members below are used by the nodes of a chain (like [MAdd], [MAddAll]
  // and [MReplace]) to implement their methods without recursion, so that
  // they work for chains of any length.

  /// The entries of this node and of the nodes [below] it.
  Iterable<MapEntry<K, V>> get chainEntries => _chainEntries(_replacements);

  Iterable<MapEntry<K, V>> _chainEntries(Map<Object?, Object?>? replacements) {
    final Iterable<MapEntry<K, V>> entries =
        ChainIterable<MapEntry<K, V>>(this, _sendOwnEntriesOfM);
    return (replacements == null)
        ? entries
        : entries.map((MapEntry<K, V> entry) => replacements.containsKey(entry.key)
            ? MapEntry<K, V>(entry.key, replacements[entry.key] as V)
            : entry);
  }

  /// The keys of this node and of the nodes [below] it.
  /// Note: Nodes created by `update` don't change the keys.
  ChainIterable<K> get chainKeys => ChainIterable<K>(this, _sendOwnKeysOfM);

  /// The values of this node and of the nodes [below] it.
  Iterable<V> get chainValues {
    final Map<Object?, Object?>? replacements = _replacements;
    return (replacements == null)
        ? ChainIterable<V>(this, _sendOwnValuesOfM)
        : _chainEntries(replacements).map((MapEntry<K, V> entry) => entry.value);
  }

  /// Same as [operator []], without recursion.
  V? chainGet(K key) {
    dynamic vOrM = this;
    while (vOrM is M) {
      vOrM = vOrM.getVOrM(key);
    }
    return vOrM as V?;
  }

  /// Same as [containsKey], without recursion.
  bool chainContainsKey(K? key) {
    dynamic boolOrM = this;
    while (boolOrM is M) {
      boolOrM = boolOrM.containsKeyOrM(key);
    }
    return boolOrM as bool;
  }

  /// Same as [contains], without recursion.
  bool chainContains(K key, V value) {
    final V? existing = this[key];
    if (existing != value) return false;
    return (value != null) || containsKey(key);
  }

  /// Same as [fillBefore], but only for the entries of this node (not the
  /// entries of the nodes [below] it).
  int fillOwnEntriesBefore(
      Map<Object?, Object?> map, List<Object?> keys, int end, Map<Object?, Object?> replacements) {
    final int start = end - length;
    int index = start;
    for (final MapEntry<K, V> entry in entries) {
      map[entry.key] = entry.value;
      keys[index++] = entry.key;
    }
    return start;
  }

  Iterable<MapEntry<K, V>> get entries;

  Iterable<K> get keys;

  Iterable<V> get values;

  Iterator<MapEntry<K, V>> get iterator;

  int get length;

  /// Used by tail-call-optimisation.
  /// Returns type [V] or [M].
  @protected
  dynamic getVOrM(K key);

  /// Used by tail-call-optimisation.
  /// Returns type [bool] or [M].
  @protected
  dynamic containsKeyOrM(K? key);

  /// Returns a new map containing the current map plus the given key:value.
  /// However, if the given key already exists in the set,
  /// it will remove the old one and add the new one.
  M<K, V> add({required K key, required V value}) {
    final bool contains = containsKey(key);
    if (!contains)
      return MAdd<K, V>(this, key, value);
    else {
      final V? oldValue = this[key];
      return (oldValue == value) //
          ? this
          : MReplace<K, V>(this, key, value);
    }
  }

  /// The entries of the given [imap] will be added to the original map.
  /// Note: [imap] entries that already exist in the original map will be overwritten
  /// with new values.
  ///
  /// If the current map is sorted, then if [keepOrder] is `false` (the default),
  /// those entries that already exist will go to the end of the new map. If
  /// [keepOrder] is `true`, those entries that already exist will be replaced in
  /// place.
  ///
  /// If the current map is NOT sorted, the [keepOrder] parameter is ignored.
  ///
  /// Note: This will NOT sort anything.
  ///
  @useResult
  M<K, V> addAll(IMap<K, V> imap, {bool keepOrder = false}) {
    if (keepOrder) {
      final Map<K, V> map = Map.fromEntries(entries.followedBy(imap.entries));
      return MFlat<K, V>.unsafe(map);
    }
    //
    else {
      // We want the entries being added to overwrite those of the original add.
      // So we have to remove the entries that are already present in the second map.
      final Map<K, V> firstMap =
          ListMap.fromEntries(entries.where((entry) => !imap.containsKey(entry.key)));

      final M<K, V> firstM = MFlat<K, V>.unsafe(firstMap);

      return MAddAll<K, V>.unsafe(firstM, imap._m);
    }
  }

  /// The [map] entries will be added to the original map.
  /// Note: [map] entries that already exist in the original map will be overwritten
  /// with new values, in place (keeping order).
  ///
  /// Note: This will NOT sort anything.
  ///
  M<K, V> addMap(Map<K, V> map) {
    final Map<K, V> newMap = Map.fromEntries(entries.followedBy(map.entries));
    return MFlat<K, V>.unsafe(newMap);
  }

  /// The [entries] will be added to the original map.
  /// Note: [entries] that already exist in the original map will overwrite
  /// those of the original map, in place (keeping order).
  ///
  /// Note: This will NOT sort anything.
  ///
  M<K, V> addEntries(Iterable<MapEntry<K, V>> entries) {
    final Map<K, V> map = Map.fromEntries(this.entries.followedBy(entries));
    return MFlat<K, V>.unsafe(map);
  }

  // TODO: Still need to implement efficiently.
  M<K, V> remove(K key) {
    return !containsKey(key) ? this : MFlat<K, V>.unsafe(unlock..remove(key));
  }

  /// Removes all entries of this map that satisfy the given [predicate].
  M<K, V> removeWhere(bool Function(K key, V value) predicate) {
    final Map<K, V> oldMap = unlock;
    final int oldLength = oldMap.length;
    final Map<K, V> newMap = oldMap..removeWhere(predicate);
    return (newMap.length == oldLength) ? this : MFlat<K, V>.unsafe(newMap);
  }

  /// Provides a view of this map as having [RK] keys and [RV] instances.
  /// May return `M<RK, RV>` or `Map<RK, RV>`.
  Map<RK, RV> cast<RK, RV>(ConfigMap config) => getFlushed(config).cast<RK, RV>();

  /// Returns `true` if there is no key/value pair in the map.
  bool get isEmpty => length == 0;

  /// Returns `true` if there is at least one key/value pair in the map.
  bool get isNotEmpty => !isEmpty;

  V? operator [](K key);

  /// Returns `true` if this map contains the given [key] with the given [value].
  bool contains(K key, V value) {
    final V? _value = this[key];
    return (_value == null) ? containsKey(key) : (_value == value);
  }

  /// Returns `true` if this map contains the given [key].
  ///
  /// Returns `true` if any of the keys in the map are equal to `key`
  /// according to the equality used by the map.
  bool containsKey(K? key);

  /// Returns `true` if this map contains the given [value].
  ///
  /// Returns `true` if any of the values in the map are equal to `value`
  /// according to the `==` operator.
  bool containsValue(V? value);

  bool containsEntry(MapEntry<K, V> entry) => contains(entry.key, entry.value);

  bool any(bool Function(K key, V value) test) =>
      entries.any((entry) => test(entry.key, entry.value));

  bool anyEntry(bool Function(MapEntry<K, V>) test) => entries.any(test);

  bool everyEntry(bool Function(MapEntry<K, V>) test) => entries.every(test);

  void forEach(void Function(K key, V value) f) =>
      entries.forEach((entry) => f(entry.key, entry.value));

  Map<K, V> where(bool Function(K key, V value) test) {
    final Map<K, V> matches = {};
    entries.forEach((entry) {
      if (test(entry.key, entry.value)) matches[entry.key] = entry.value;
    });
    return matches;
  }
}

/// **Don't use this class**.
@visibleForTesting
class InternalsForTestingPurposesIMap {
  IMap imap;

  InternalsForTestingPurposesIMap(this.imap);

  /// To access the private counter, add this to the test file:
  ///
  /// ```dart
  /// extension TestExtension on IMap {
  ///   int get counter => InternalsForTestingPurposesIMap(this).counter;
  /// }
  /// ```
  int get counter => imap._counter;
}

String _keyToJson(Object? key) {
  if (key == null) {
    return 'null';
  }
  //
  else if (key is String) {
    return key;
  }
  //
  else if (key is num || key is bool || key is DateTime || key is BigInt || key is Uri) {
    return key.toString();
  }
  //
  else if (key is Enum) {
    return key.name;
  }
  //
  // For example, json_serializable generates `(value) => value` for keys with a `toJson` method,
  // expecting it to be called later, like `jsonEncode` does for values.
  else {
    Object? json;
    try {
      json = (key as dynamic).toJson();
    }
    // There is no other way to know if the key has a `toJson` method.
    // ignore: avoid_catching_errors
    on NoSuchMethodError {
      throw Exception('IMap key $key of type ${key.runtimeType} not serializable to/from json');
    }
    return _keyToJson(json);
  }
}

K _keyFromJson<K>(String key, K Function(Object?) fromJsonK) {
  if (key == 'null' && null is K) return fromJsonK(null);

  final Object? parsedKey = _parsePrimitiveKey<K>(key);
  if (parsedKey == null) return fromJsonK(key);

  try {
    return fromJsonK(parsedKey);
  } catch (error, stackTrace) {
    // Maybe fromJsonK expects the JSON key string, like `(value) => int.parse(value as String)`.
    try {
      return fromJsonK(key);
    } catch (_) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

/// Returns the parsed [key] when [K] is `bool`, `int`, `double` or `num` (or nullable),
/// since json_serializable generates `fromJsonK` functions like `(value) => value as bool` and
/// `(value) => (value as num).toInt()` for them. Otherwise, returns null.
Object? _parsePrimitiveKey<K>(String key) {
  if (_isType<K, bool>()) return (key == 'true') ? true : ((key == 'false') ? false : null);
  if (_isType<K, int>()) return int.tryParse(key);
  if (_isType<K, double>()) return double.tryParse(key);
  if (_isType<K, num>()) return num.tryParse(key);
  return null;
}

/// Returns true if [K] is exactly [T] or `T?`. Note `K == T` would not work for `T?`, and
/// `value is K` would also be true when [K] is a supertype like `Object` or `dynamic`.
bool _isType<K, T>() =>
    (<K>[] is List<T> && <T>[] is List<K>) || (<K>[] is List<T?> && <T?>[] is List<K>);
