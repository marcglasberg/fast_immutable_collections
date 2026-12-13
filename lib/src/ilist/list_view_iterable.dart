// Developed by Marcelo Glasberg (2021) https://glasberg.dev and https://github.com/marcglasberg
// and Philippe Fanaro https://github.com/psygo
// For more info, see: https://pub.dartlang.org/packages/fast_immutable_collections

/// Use Iterable's sequential algorithms instead of ListBase's indexed
/// algorithms for a list backed by an unflushed chain. The iterator must
/// come from the view so that it sees writes during traversal.
class ListViewIterable<T> extends Iterable<T> {
  final List<T> _view;

  ListViewIterable(this._view);

  @override
  Iterator<T> get iterator => _view.iterator;

  @override
  int get length => _view.length;
}
