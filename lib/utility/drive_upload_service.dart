import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'drive_upload_config.dart';
import 'drive_upload_policy.dart';

/// A photo the browser file picker returned, before size checks.
class PickedDriveImage {
  const PickedDriveImage({
    required this.bytes,
    this.fileName,
    this.mimeType,
  });

  final Uint8List bytes;
  final String? fileName;
  final String? mimeType;
}

/// Bytes ready to POST to the Apps Script web app.
class PreparedDriveImage {
  const PreparedDriveImage({
    required this.bytes,
    required this.mimeType,
    required this.fileName,
  });

  final Uint8List bytes;
  final String mimeType;
  final String fileName;
}

/// A file the web app stored in Drive.
class DriveUploadedImage {
  const DriveUploadedImage({
    required this.url,
    required this.fileId,
    required this.name,
  });

  final String url;
  final String fileId;
  final String name;
}

/// A Drive folder the web app created under the upload root.
class DriveEnsuredFolder {
  const DriveEnsuredFolder({
    required this.folderId,
    required this.url,
    required this.name,
  });

  final String folderId;
  final String url;
  final String name;
}

/// Newest first. The same URL is kept once (first copy wins).
List<DriveExistingImage> mergeDriveExistingImages(
  Iterable<DriveExistingImage> images,
) {
  final byUrl = <String, DriveExistingImage>{};
  for (final image in images) {
    if (image.url.isEmpty) continue;
    byUrl.putIfAbsent(image.url, () => image);
  }
  final list = byUrl.values.toList();
  list.sort((a, b) {
    final aTime = a.createdTime;
    final bTime = b.createdTime;
    if (aTime == null && bTime == null) return a.name.compareTo(b.name);
    if (aTime == null) return 1;
    if (bTime == null) return -1;
    final byDate = bTime.compareTo(aTime);
    if (byDate != 0) return byDate;
    return a.name.compareTo(b.name);
  });
  return list;
}

/// One image already in the upload folder.
class DriveExistingImage {
  const DriveExistingImage({
    required this.fileId,
    required this.name,
    required this.url,
    this.createdTime,
  });

  final String fileId;
  final String name;
  final String url;
  final DateTime? createdTime;
}

/// User-facing failure from pick, compress, or upload.
class DriveUploadException implements Exception {
  DriveUploadException(this.message, {this.tooLarge = false});

  final String message;
  final bool tooLarge;

  @override
  String toString() => message;
}

/// Picks, compresses, and uploads a photo to the Apps Script web app.
class DriveUploadService {
  DriveUploadService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const _allowedMimeTypes = <String>{
    'image/jpeg',
    'image/png',
    'image/webp',
    'image/gif',
  };

  static const _couldNotCompress =
      'This photo could not be compressed. Try a JPEG or PNG.';

  /// Opens the browser file picker. Returns null when the user cancels.
  Future<PickedDriveImage?> pickImage() async {
    final XFile? file;
    try {
      file = await _picker.pickImage(source: ImageSource.gallery);
    } catch (error, stack) {
      debugPrint('Image picker failed: $error\n$stack');
      throw DriveUploadException(
        'Choose a photo from your computer and try again.',
      );
    }
    if (file == null) return null;
    return _readPickedFile(file);
  }

  /// Multi-select from the device gallery. Returns null when the user cancels
  /// with nothing selected.
  Future<List<PickedDriveImage>?> pickImages() async {
    final List<XFile> files;
    try {
      files = await _picker.pickMultiImage();
    } catch (error, stack) {
      debugPrint('Image multi-picker failed: $error\n$stack');
      throw DriveUploadException(
        'Choose photos from your computer and try again.',
      );
    }
    if (files.isEmpty) return null;
    final images = <PickedDriveImage>[];
    for (final file in files) {
      images.add(await _readPickedFile(file));
    }
    return images;
  }

  Future<PickedDriveImage> _readPickedFile(XFile file) async {
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (error, stack) {
      debugPrint('Reading picked image failed: $error\n$stack');
      throw DriveUploadException('That photo could not be read. Try another.');
    }
    if (bytes.isEmpty) {
      throw DriveUploadException('That photo is empty. Try another.');
    }
    return PickedDriveImage(
      bytes: bytes,
      fileName: file.name,
      mimeType: file.mimeType,
    );
  }

  /// Applies the size policy. Throws [DriveUploadException] when the file
  /// cannot be uploaded.
  Future<PreparedDriveImage> prepareImage(PickedDriveImage picked) async {
    if (picked.bytes.isEmpty) {
      throw DriveUploadException('That photo is empty. Try another.');
    }
    final action = DriveUploadPolicy.actionForSize(picked.bytes.length);
    if (action == DriveUploadAction.reject) {
      throw DriveUploadException(
        'This photo is over 15 MB. Choose a smaller one.',
        tooLarge: true,
      );
    }

    final originalMime = _resolveMime(
      bytes: picked.bytes,
      mimeType: picked.mimeType,
      fileName: picked.fileName,
    );
    if (action == DriveUploadAction.passthrough && originalMime != null) {
      return PreparedDriveImage(
        bytes: picked.bytes,
        mimeType: originalMime,
        fileName: _safeFileName(picked.fileName, originalMime),
      );
    }

    final compressed = await _compressToJpeg(picked.bytes);
    if (compressed.length > DriveUploadConfig.hardCapBytes) {
      throw DriveUploadException(
        'This photo is over 15 MB. Choose a smaller one.',
        tooLarge: true,
      );
    }
    // Keep an allowed original when JPEG did not make it smaller.
    if (originalMime != null && compressed.length >= picked.bytes.length) {
      return PreparedDriveImage(
        bytes: picked.bytes,
        mimeType: originalMime,
        fileName: _safeFileName(picked.fileName, originalMime),
      );
    }
    return PreparedDriveImage(
      bytes: compressed,
      mimeType: 'image/jpeg',
      fileName: _stampedFileName('jpg'),
    );
  }

  /// Creates a child folder under [parentFolderId], or under the upload root
  /// when [parentFolderId] is null.
  Future<DriveEnsuredFolder> ensureFolder({
    required String name,
    String? parentFolderId,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw DriveUploadException('Folder name is required.');
    }
    final uri = _webAppUri();
    final payload = <String, String>{
      'secret': DriveUploadConfig.secret.trim(),
      'action': 'ensureFolder',
      'name': trimmedName,
    };
    final parent = parentFolderId?.trim() ?? '';
    if (parent.isNotEmpty) {
      payload['parentFolderId'] = parent;
    }
    final http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'text/plain'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw DriveUploadException(
        'Creating the folder timed out. Check your connection and try again.',
      );
    } catch (error, stack) {
      debugPrint('Drive ensureFolder failed: $error\n$stack');
      throw DriveUploadException(
        'Could not create the photo folder. Check your connection and try again.',
      );
    }
    final body = _decodeObject(
      response,
      fallback: 'The upload service did not return a folder id.',
    );
    if (body['success'] != true) {
      throw DriveUploadException(_errorText(body, 'Could not create folder.'));
    }
    final folderId = body['folderId'];
    if (folderId is! String || folderId.isEmpty) {
      throw DriveUploadException(
          'The upload service did not return a folder id.');
    }
    final url = body['url'];
    final folderName = body['name'];
    return DriveEnsuredFolder(
      folderId: folderId,
      url: url is String && url.isNotEmpty
          ? url
          : 'https://drive.google.com/drive/folders/$folderId',
      name: folderName is String && folderName.isNotEmpty
          ? folderName
          : trimmedName,
    );
  }

  /// POSTs [image] as text/plain JSON so the browser skips the CORS preflight.
  ///
  /// [folderId] must be under the script `FOLDER_ID` root (usually the
  /// leader's current month folder).
  Future<DriveUploadedImage> upload(
    PreparedDriveImage image, {
    required String folderId,
  }) async {
    final targetFolderId = folderId.trim();
    if (targetFolderId.isEmpty) {
      throw DriveUploadException('Upload folder is missing.');
    }
    final uri = _webAppUri();
    final payload = jsonEncode(<String, String>{
      'secret': DriveUploadConfig.secret.trim(),
      'fileName': image.fileName,
      'mimeType': image.mimeType,
      'base64': base64Encode(image.bytes),
      'folderId': targetFolderId,
    });
    final http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'text/plain'},
            body: payload,
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw DriveUploadException(
        'The upload timed out. Check your connection and try again.',
      );
    } catch (error, stack) {
      debugPrint('Drive upload failed: $error\n$stack');
      throw DriveUploadException(
        'Could not reach the upload service. Check your connection and try again.',
      );
    }
    final body = _decodeObject(
      response,
      fallback: 'The upload service did not return a photo link.',
    );
    if (body['success'] != true) {
      throw DriveUploadException(_errorText(body, 'Upload failed.'));
    }
    final url = body['url'];
    final fileId = body['fileId'];
    if (url is! String || url.isEmpty || fileId is! String || fileId.isEmpty) {
      throw DriveUploadException(
          'The upload service did not return a photo link.');
    }
    final name = body['name'];
    return DriveUploadedImage(
      url: url,
      fileId: fileId,
      name: name is String && name.isNotEmpty ? name : image.fileName,
    );
  }

  /// Photos already in [folderId], newest first.
  Future<List<DriveExistingImage>> listImages({
    required String folderId,
  }) async {
    final targetFolderId = folderId.trim();
    if (targetFolderId.isEmpty) {
      throw DriveUploadException('Photo folder is missing.');
    }
    final base = _webAppUri();
    final uri = base.replace(
      queryParameters: <String, String>{
        ...base.queryParameters,
        'secret': DriveUploadConfig.secret.trim(),
        'folderId': targetFolderId,
      },
    );
    final http.Response response;
    try {
      response = await http.get(uri).timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw DriveUploadException(
        'Loading photos timed out. Check your connection and try again.',
      );
    } catch (error, stack) {
      debugPrint('Drive photo list failed: $error\n$stack');
      throw DriveUploadException(
        'Could not load existing photos. Check your connection and try again.',
      );
    }
    final body = _decodeObject(
      response,
      fallback: 'The upload service did not return a photo list.',
    );
    if (body['success'] != true) {
      throw DriveUploadException(_errorText(body, 'Could not load photos.'));
    }
    final rawFiles = body['files'];
    if (rawFiles is! List) return const [];
    final images = <DriveExistingImage>[];
    for (final raw in rawFiles) {
      if (raw is! Map) continue;
      final url = raw['url'];
      final fileId = raw['fileId'];
      if (url is! String ||
          url.isEmpty ||
          fileId is! String ||
          fileId.isEmpty) {
        continue;
      }
      final name = raw['name'];
      final createdRaw = raw['createdTime'];
      images.add(
        DriveExistingImage(
          fileId: fileId,
          name: name is String && name.isNotEmpty ? name : 'Photo',
          url: url,
          createdTime:
              createdRaw is String ? DateTime.tryParse(createdRaw) : null,
        ),
      );
    }
    return images;
  }

  Future<Uint8List> _compressToJpeg(Uint8List bytes) async {
    try {
      final compressed = await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: DriveUploadConfig.maxEdgePx,
        minHeight: DriveUploadConfig.maxEdgePx,
        quality: DriveUploadConfig.jpegQuality,
        format: CompressFormat.jpeg,
      );
      if (compressed.isEmpty) {
        throw DriveUploadException(_couldNotCompress);
      }
      return compressed;
    } on DriveUploadException {
      rethrow;
    } catch (error, stack) {
      debugPrint('Image compress failed: $error\n$stack');
      throw DriveUploadException(_couldNotCompress);
    }
  }

  Uri _webAppUri() {
    if (!DriveUploadConfig.isConfigured) {
      throw DriveUploadException('Photo upload is not configured.');
    }
    final uri = Uri.tryParse(DriveUploadConfig.webAppUrl.trim());
    if (uri == null || !uri.hasScheme || uri.scheme != 'https') {
      throw DriveUploadException('Photo upload is not configured.');
    }
    return uri;
  }

  Map<String, dynamic> _decodeObject(
    http.Response response, {
    required String fallback,
  }) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw DriveUploadException('$fallback (${response.statusCode}).');
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (error) {
      debugPrint('Drive upload response was not JSON: $error');
    }
    throw DriveUploadException(fallback);
  }

  String _errorText(Map<String, dynamic> body, String fallback) {
    final error = body['error'];
    if (error is String && error.trim().isNotEmpty) return error.trim();
    return fallback;
  }

  String? _resolveMime({
    required Uint8List bytes,
    String? mimeType,
    String? fileName,
  }) {
    final sniffed = _mimeFromBytes(bytes);
    if (sniffed != null) return sniffed;
    final declared = _normalizeMime(mimeType);
    if (declared != null) return declared;
    return _mimeFromName(fileName);
  }

  String? _normalizeMime(String? mimeType) {
    final raw = mimeType?.toLowerCase().split(';').first.trim() ?? '';
    if (raw == 'image/jpg' || raw == 'image/pjpeg') return 'image/jpeg';
    if (_allowedMimeTypes.contains(raw)) return raw;
    return null;
  }

  String? _mimeFromName(String? fileName) {
    final lower = fileName?.toLowerCase().trim() ?? '';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return null;
  }

  String? _mimeFromBytes(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46) {
      return 'image/gif';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return null;
  }

  String _safeFileName(String? raw, String mimeType) {
    var name = (raw ?? '').trim();
    final slash = name.lastIndexOf(RegExp(r'[/\\]'));
    if (slash != -1) name = name.substring(slash + 1);
    name = name.replaceAll(RegExp(r'[^\w.\- ]+'), '_').trim();
    if (name.isEmpty || name == '.' || name == '..') {
      return _stampedFileName(_extensionFor(mimeType));
    }
    if (name.length > 120) name = name.substring(0, 120);
    return name;
  }

  String _stampedFileName(String extension) {
    final now = DateTime.now().toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}${two(now.second)}';
    return 'photo-$stamp.$extension';
  }

  String _extensionFor(String mimeType) {
    switch (mimeType) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      case 'image/gif':
        return 'gif';
      default:
        return 'jpg';
    }
  }
}
