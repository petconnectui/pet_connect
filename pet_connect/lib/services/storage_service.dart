import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// A picked file's contents and name. Works on web, Android and iOS
/// (the web has no file paths, so we always upload the bytes).
class PickedUpload {
  const PickedUpload({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;

  bool get isImage => RegExp(r'\.(jpe?g|png|gif|webp|heic)$', caseSensitive: false).hasMatch(name);
}

/// Uploads files to Supabase Storage. Files go in a folder named after the
/// user's id ({uid}/...), which the storage policies require.
///
/// media     - public bucket: profile, pet and business photos (returns a URL)
/// documents - private bucket: provider ID / licence (returns a path; admins
///             open it with [documentUrl])
class StorageService {
  SupabaseClient get _db => Supabase.instance.client;

  String _path(String folder, String fileName) {
    final uid = _db.auth.currentUser!.id;
    final name = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return '$uid/$folder/${DateTime.now().millisecondsSinceEpoch}_$name';
  }

  static String _contentType(String name) {
    final n = name.toLowerCase();
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.jpg') || n.endsWith('.jpeg')) return 'image/jpeg';
    if (n.endsWith('.gif')) return 'image/gif';
    if (n.endsWith('.webp')) return 'image/webp';
    if (n.endsWith('.heic')) return 'image/heic';
    if (n.endsWith('.pdf')) return 'application/pdf';
    return 'application/octet-stream';
  }

  Future<String> _upload(String bucket, String folder, PickedUpload file) async {
    final path = _path(folder, file.name);
    await _db.storage.from(bucket).uploadBinary(
          path,
          file.bytes,
          fileOptions: FileOptions(contentType: _contentType(file.name), upsert: false),
        );
    return path;
  }

  /// Removes every file the signed-in user uploaded. Files are kept as {uid}/{folder}/{file}.
  Future<void> deleteMyFiles() async {
    final uid = _db.auth.currentUser!.id;
    for (final bucket in ['media', 'documents']) {
      final storage = _db.storage.from(bucket);
      for (final folder in await storage.list(path: uid)) {
        final files = await storage.list(path: '$uid/${folder.name}', searchOptions: const SearchOptions(limit: 1000));
        if (files.isNotEmpty) await storage.remove([for (final f in files) '$uid/${folder.name}/${f.name}']);
      }
    }
  }

  /// Returns a public URL to save in the database.
  Future<String> uploadMedia(PickedUpload file, {String folder = 'photos'}) async {
    final path = await _upload('media', folder, file);
    return _db.storage.from('media').getPublicUrl(path);
  }

  /// Returns the storage path to save in providers.documents.
  Future<String> uploadDocument(PickedUpload file, {required String kind}) => _upload('documents', kind, file);

  /// A link to a private document that works for one hour.
  Future<String> documentUrl(String path) => _db.storage.from('documents').createSignedUrl(path, 3600);
}
