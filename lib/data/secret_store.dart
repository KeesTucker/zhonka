import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// SecretStore keeps the CalDAV password out of Hive, which isn't encrypted.
abstract interface class SecretStore {
  Future<String?> readPassword();
  Future<void> savePassword(String password);
  Future<void> deletePassword();
}

// coverage:ignore-start
class KeystoreSecretStore implements SecretStore {
  static const _passwordKey = 'caldav-password';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> readPassword() => _storage.read(key: _passwordKey);

  @override
  Future<void> savePassword(String password) => _storage.write(key: _passwordKey, value: password);

  @override
  Future<void> deletePassword() => _storage.delete(key: _passwordKey);
}
// coverage:ignore-end
