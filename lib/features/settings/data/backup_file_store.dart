import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../domain/backup.dart';

/// Lets the user choose where a backup is saved and which file to restore.
class DeviceBackupFileStore implements BackupFileStore {
  const DeviceBackupFileStore();

  @override
  Future<bool> save(String fileName, String contents) async {
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(utf8.encode(contents)),
      mimeType: 'application/json',
    );
    return saved != null;
  }

  @override
  Future<String?> read() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return null;
    return utf8.decode(await file.readAsBytes());
  }
}
