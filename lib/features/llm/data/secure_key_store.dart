import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/repositories.dart';

/// Stores API keys in the platform Keychain/Keystore. The iOS keychain item is
/// device-only and never migrates to a new device; Android wraps the value with
/// a Keystore key that backups cannot restore.
class SecureLlmKeyStore implements LlmKeyStore {
  SecureLlmKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
            aOptions: AndroidOptions(migrateWithBackup: false),
          );

  final FlutterSecureStorage _storage;

  static String _key(int providerId) => 'llm_api_key_$providerId';

  @override
  Future<String?> read(int providerId) => _storage.read(key: _key(providerId));

  @override
  Future<void> write(int providerId, String apiKey) =>
      _storage.write(key: _key(providerId), value: apiKey.trim());

  @override
  Future<void> delete(int providerId) => _storage.delete(key: _key(providerId));
}
