import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/single_flight_auth_interceptor.dart';
import 'receipt_models.dart';

class ReceiptRepository {
  const ReceiptRepository(this._dio);

  final Dio _dio;

  Future<ReceiptModel> scanReceipt({
    required Uint8List imageBytes,
    required String filename,
    String mimeType = 'image/jpeg',
    String? ocrText,
  }) async {
    FormData buildFormData() {
      final trimmedOcr = ocrText?.trim();
      return FormData.fromMap({
        'image': MultipartFile.fromBytes(
          imageBytes,
          filename: filename,
          contentType: DioMediaType.parse(mimeType),
        ),
        if (trimmedOcr != null && trimmedOcr.isNotEmpty) 'ocr_text': trimmedOcr,
      });
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/receipts/scan',
        data: buildFormData(),
        options: Options(
          extra: {
            SingleFlightAuthInterceptor.formDataBuilderExtraKey: buildFormData,
          },
        ),
      );
      return ReceiptModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<ReceiptModel> getReceipt(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/receipts/$id');
      return ReceiptModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<Uint8List> getReceiptImageBytes(String id) async {
    try {
      final response = await _dio.get<List<int>>(
        '/receipts/$id/image',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }
}

final receiptRepositoryProvider = Provider<ReceiptRepository>((ref) {
  return ReceiptRepository(ref.watch(apiDioProvider));
});
