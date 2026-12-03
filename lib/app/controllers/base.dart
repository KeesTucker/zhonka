import 'package:flutter/foundation.dart';

/// StateController holds a screen's state as one immutable object. A change builds a new copy and [emit]s it,
/// so every state change goes through one place.
abstract class StateController<S> extends ChangeNotifier {
  StateController(this._state);

  S _state;
  final _watchedSources = <(Listenable, VoidCallback)>[];

  S get state => _state;

  @protected
  void emit(S nextState) {
    _state = nextState;
    notifyListeners();
  }

  /// Re-derives the state with [rebuildFromSources] whenever [source] fires.
  @protected
  void watch(Listenable source) {
    void onSourceChanged() => emit(rebuildFromSources(_state));
    source.addListener(onSourceChanged);
    _watchedSources.add((source, onSourceChanged));
  }

  /// The state recomputed from the repositories, keeping whatever only the screen knows (a toggle, a draft).
  @protected
  S rebuildFromSources(S current) => current;

  @override
  void dispose() {
    for (final (source, listener) in _watchedSources) {
      source.removeListener(listener);
    }
    super.dispose();
  }
}
