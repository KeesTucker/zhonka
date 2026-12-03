import '../formatting.dart';
import '../services.dart';
import 'base.dart';

final class AccountState {
  const AccountState({
    required this.serverUrl,
    required this.username,
    required this.password,
    required this.connectedServerUrl,
    required this.connectedUsername,
    required this.syncStatusText,
    required this.errorMessage,
  });

  /// The form, used while no account is connected.
  final String serverUrl;
  final String username;
  final String password;

  final String? connectedServerUrl;
  final String? connectedUsername;
  final String syncStatusText;
  final String? errorMessage;

  bool get isConnected => connectedServerUrl != null;

  AccountState copyWith({String? serverUrl, String? username, String? password}) => AccountState(
    serverUrl: serverUrl ?? this.serverUrl,
    username: username ?? this.username,
    password: password ?? this.password,
    connectedServerUrl: connectedServerUrl,
    connectedUsername: connectedUsername,
    syncStatusText: syncStatusText,
    errorMessage: errorMessage,
  );

  AccountState withErrorMessage(String? message) => AccountState(
    serverUrl: serverUrl,
    username: username,
    password: password,
    connectedServerUrl: connectedServerUrl,
    connectedUsername: connectedUsername,
    syncStatusText: syncStatusText,
    errorMessage: message,
  );
}

class AccountController extends StateController<AccountState> {
  AccountController(this._services)
    : super(_buildState(_services, serverUrl: '', username: '', password: '', errorMessage: null)) {
    watch(_services.settings.changes);
  }

  final AppServices _services;

  @override
  AccountState rebuildFromSources(AccountState current) => _buildState(
    _services,
    serverUrl: current.serverUrl,
    username: current.username,
    password: current.password,
    errorMessage: current.errorMessage,
  );

  static AccountState _buildState(
    AppServices services, {
    required String serverUrl,
    required String username,
    required String password,
    required String? errorMessage,
  }) {
    final account = services.account.current();
    return AccountState(
      serverUrl: serverUrl,
      username: username,
      password: password,
      connectedServerUrl: account?.serverUrl,
      connectedUsername: account?.username,
      syncStatusText: describeSyncStatus(services.sync.status(), today: services.today()),
      errorMessage: errorMessage,
    );
  }

  void setServerUrl(String serverUrl) => emit(state.copyWith(serverUrl: serverUrl));
  void setUsername(String username) => emit(state.copyWith(username: username));
  void setPassword(String password) => emit(state.copyWith(password: password));

  /// Returns true once connected; otherwise the state carries the error.
  Future<bool> connect() async {
    emit(state.withErrorMessage(null));
    final errorMessage = await _services.account.connect(
      serverUrl: state.serverUrl,
      username: state.username,
      password: state.password,
    );
    emit(state.withErrorMessage(errorMessage).copyWith(password: errorMessage == null ? '' : null));
    final isConnected = errorMessage == null;
    return isConnected;
  }

  Future<void> disconnect() => _services.account.disconnect();

  Future<void> syncNow() => _services.sync.syncNow();
}
