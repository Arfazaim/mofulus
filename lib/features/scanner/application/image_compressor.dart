import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

class CompressedImage {
  const CompressedImage({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String filename;
  final String mimeType;
}

class ImageCompressor {
  const ImageCompressor();

  static const int _maxSizeBytes = 1500 * 1024; // 1.5 MB target

  Future<CompressedImage> compressFile(String filePath) async {
    try {
      final firstPass = await FlutterImageCompress.compressWithFile(
        filePath,
        minWidth: 1600,
        minHeight: 1600,
        quality: 85,
        format: CompressFormat.jpeg,
        autoCorrectionAngle: true,
      );

      if (firstPass != null && firstPass.isNotEmpty) {
        if (firstPass.length <= _maxSizeBytes) {
          return CompressedImage(
            bytes: firstPass,
            filename: 'receipt.jpg',
            mimeType: 'image/jpeg',
          );
        }
        return await compressBytesMore(firstPass);
      }
    } catch (_) {
      // Fallback to raw bytes if platform compressor is unavailable.
    }

    final raw = await File(filePath).readAsBytes();
    return CompressedImage(
      bytes: raw,
      filename: 'receipt.jpg',
      mimeType: 'image/jpeg',
    );
  }

  Future<CompressedImage> compressBytesMore(Uint8List bytes) async {
    try {
      final smaller = await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: 1200,
        minHeight: 1200,
        quality: 68,
        format: CompressFormat.jpeg,
        autoCorrectionAngle: true,
      );
      if (smaller.isNotEmpty) {
        return CompressedImage(
          bytes: smaller,
          filename: 'receipt.jpg',
          mimeType: 'image/jpeg',
        );
      }
    } catch (_) {
      // Fallback to original bytes.
    }
    return CompressedImage(
      bytes: bytes,
      filename: 'receipt.jpg',
      mimeType: 'image/jpeg',
    );
  }
}
