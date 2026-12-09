import 'dart:typed_data';

import '/services/cloudinary_service.dart';

/// Backwards-compatible upload entry point for older FlutterFlow screens.
/// Files are uploaded to the same Cloudinary account as the primary product
/// creation flow. No Firebase Storage SDK or Firebase project is involved.
Future<String?> uploadData(String path, Uint8List data) {
  final filename = path.split('/').last;
  return CloudinaryService.upload(
    data,
    filename: filename.isEmpty ? null : filename,
    folder: 'zannext/products',
  );
}
