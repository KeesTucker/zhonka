import '../formatting.dart';
import '../services.dart';
import 'base.dart';

/// SharedPersonRow is one person (or group) the list is shared with, ready to show.
final class SharedPersonRow {
  const SharedPersonRow({required this.shareeHref, required this.name, required this.accessText});
  final String shareeHref;
  final String name;
  final String accessText;
}

final class ListSharingState {
  const ListSharingState({
    this.isLoading = true,
    this.people = const [],
    this.username = '',
    this.loadErrorMessage,
    this.shareErrorMessage,
  });

  final bool isLoading;
  final List<SharedPersonRow> people;

  /// The form: who to share with next.
  final String username;

  /// Why this list can't be shared at all, e.g. there is no account.
  final String? loadErrorMessage;

  /// Why the last attempt to share failed.
  final String? shareErrorMessage;

  /// Typing clears the last error.
  ListSharingState withUsername(String username) =>
      ListSharingState(isLoading: isLoading, people: people, username: username, loadErrorMessage: loadErrorMessage);

  ListSharingState withPeople(List<SharedPersonRow> people) =>
      ListSharingState(isLoading: false, people: people, username: username);

  ListSharingState withLoadError(String message) => ListSharingState(isLoading: false, loadErrorMessage: message);

  ListSharingState withShareError(String message) =>
      ListSharingState(isLoading: false, people: people, username: username, shareErrorMessage: message);
}

class ListSharingController extends StateController<ListSharingState> {
  ListSharingController(this._services, {required this.listId}) : super(const ListSharingState());

  final AppServices _services;
  final String listId;
  bool _isDisposed = false;

  Future<void> load() async {
    final result = await _services.listSharing.peopleWithAccess(listId);
    final errorMessage = result.errorMessage;
    _emitWhileOpen(errorMessage == null ? state.withPeople(_rows(result)) : state.withLoadError(errorMessage));
  }

  void setUsername(String username) => emit(state.withUsername(username));

  /// Shares with the username in the form. A failure shows in the state.
  Future<void> share() async {
    final result = await _services.listSharing.shareList(listId, username: state.username);
    final errorMessage = result.errorMessage;
    _emitWhileOpen(
      errorMessage == null ? state.withPeople(_rows(result)).withUsername('') : state.withShareError(errorMessage),
    );
  }

  /// Returns an error message, or null once they have lost access.
  Future<String?> stopSharingWith(SharedPersonRow person) async {
    final result = await _services.listSharing.stopSharingList(listId, shareeHref: person.shareeHref);
    if (result.errorMessage == null) _emitWhileOpen(state.withPeople(_rows(result)));
    return result.errorMessage;
  }

  static List<SharedPersonRow> _rows(ListSharingResult result) => [
    for (final share in result.shares)
      SharedPersonRow(
        shareeHref: share.shareeHref,
        name: share.displayName,
        accessText: describeShareAccess(canEdit: share.canEdit),
      ),
  ];

  /// The dialog can close while the server is still answering.
  void _emitWhileOpen(ListSharingState nextState) {
    if (!_isDisposed) emit(nextState);
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
