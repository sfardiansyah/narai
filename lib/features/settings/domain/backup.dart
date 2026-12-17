enum BackupError { invalidFile, unsupportedSchemaVersion }

class BackupException implements Exception {
  const BackupException.invalid()
    : error = BackupError.invalidFile,
      foundVersion = null,
      supportedVersion = null;

  const BackupException.unsupportedVersion({
    required this.foundVersion,
    required this.supportedVersion,
  }) : error = BackupError.unsupportedSchemaVersion;

  final BackupError error;
  final int? foundVersion;
  final int? supportedVersion;

  String get message => switch (error) {
    BackupError.invalidFile => 'This is not a valid Seikai backup.',
    BackupError.unsupportedSchemaVersion =>
      'Backup schema version $foundVersion is not supported. '
          'This app uses version $supportedVersion.',
  };

  @override
  String toString() => message;
}

abstract interface class BackupRepository {
  Future<String> export();

  Future<void> import(String contents);
}

abstract interface class BackupFileStore {
  /// Writes the backup to a file and returns false when the user cancels.
  Future<bool> save(String fileName, String contents);

  /// Returns the chosen file's contents, or null when the user cancels.
  Future<String?> read();
}
