import 'package:dio/dio.dart';

enum ApiErrorCode {
  validationError,
  unauthenticated,
  forbidden,
  notFound,
  conflict,
  receiptUnprocessable,
  payloadTooLarge,
  rateLimited,
  internal,
  network,
  unknown,
}

class ApiFieldError {
  const ApiFieldError({required this.field, required this.issue});

  final String field;
  final String issue;

  factory ApiFieldError.fromJson(Map<String, dynamic> json) {
    return ApiFieldError(
      field: json['field'] as String? ?? '',
      issue: json['issue'] as String? ?? '',
    );
  }
}

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details = const [],
    this.requestId,
    this.retryAfterSeconds,
  });

  final int? statusCode;
  final ApiErrorCode code;
  final String message;
  final List<ApiFieldError> details;
  final String? requestId;
  final int? retryAfterSeconds;

  String? fieldError(String field) {
    for (final detail in details) {
      if (detail.field == field && detail.issue.isNotEmpty) {
        return detail.issue;
      }
    }
    return null;
  }

  String get displayMessage {
    if (code == ApiErrorCode.internal &&
        requestId != null &&
        requestId!.isNotEmpty) {
      return '$message (ID: $requestId)';
    }
    return message;
  }

  factory ApiException.fromDio(DioException err) {
    final res = err.response;
    final status = res?.statusCode;
    final requestId = res?.headers.value('x-request-id');
    final retryAfterRaw = res?.headers.value('retry-after');
    final retryAfter = retryAfterRaw == null ? null : int.tryParse(retryAfterRaw);

    final data = res?.data;
    if (data is Map<String, dynamic> && data['error'] is Map<String, dynamic>) {
      final errorBody = data['error'] as Map<String, dynamic>;
      final rawCode = errorBody['code'] as String?;
      final parsedCode = _parseCode(rawCode, status);
      final rawDetails = errorBody['details'];
      final details = rawDetails is List
          ? rawDetails
              .whereType<Map<String, dynamic>>()
              .map(ApiFieldError.fromJson)
              .toList(growable: false)
          : const <ApiFieldError>[];
      final msg = (errorBody['message'] as String?)?.trim();
      return ApiException(
        statusCode: status,
        code: parsedCode,
        message: (msg != null && msg.isNotEmpty)
            ? msg
            : _fallbackMessage(parsedCode),
        details: details,
        requestId: requestId,
        retryAfterSeconds: retryAfter,
      );
    }

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return ApiException(
        statusCode: status,
        code: ApiErrorCode.network,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        requestId: requestId,
      );
    }

    final fallbackCode = _parseCode(null, status);
    return ApiException(
      statusCode: status,
      code: fallbackCode,
      message: _fallbackMessage(fallbackCode),
      requestId: requestId,
      retryAfterSeconds: retryAfter,
    );
  }

  static ApiErrorCode _parseCode(String? code, int? status) {
    switch (code) {
      case 'VALIDATION_ERROR':
        return ApiErrorCode.validationError;
      case 'UNAUTHENTICATED':
        return ApiErrorCode.unauthenticated;
      case 'FORBIDDEN':
        return ApiErrorCode.forbidden;
      case 'NOT_FOUND':
        return ApiErrorCode.notFound;
      case 'CONFLICT':
        return ApiErrorCode.conflict;
      case 'RECEIPT_UNPROCESSABLE':
        return ApiErrorCode.receiptUnprocessable;
      case 'PAYLOAD_TOO_LARGE':
        return ApiErrorCode.payloadTooLarge;
      case 'RATE_LIMITED':
        return ApiErrorCode.rateLimited;
      case 'INTERNAL':
        return ApiErrorCode.internal;
    }
    return switch (status) {
      400 => ApiErrorCode.validationError,
      401 => ApiErrorCode.unauthenticated,
      403 => ApiErrorCode.forbidden,
      404 => ApiErrorCode.notFound,
      409 => ApiErrorCode.conflict,
      413 => ApiErrorCode.payloadTooLarge,
      422 => ApiErrorCode.receiptUnprocessable,
      429 => ApiErrorCode.rateLimited,
      final s? when s >= 500 => ApiErrorCode.internal,
      _ => ApiErrorCode.unknown,
    };
  }

  static String _fallbackMessage(ApiErrorCode code) {
    return switch (code) {
      ApiErrorCode.validationError => 'Periksa kembali data yang dimasukkan.',
      ApiErrorCode.unauthenticated => 'Sesi berakhir. Silakan masuk kembali.',
      ApiErrorCode.forbidden => 'Aksi ini tidak diizinkan.',
      ApiErrorCode.notFound => 'Data tidak ditemukan.',
      ApiErrorCode.conflict => 'Terjadi konflik data.',
      ApiErrorCode.receiptUnprocessable => 'Struk tidak dapat dibaca.',
      ApiErrorCode.payloadTooLarge => 'Ukuran berkas terlalu besar.',
      ApiErrorCode.rateLimited => 'Terlalu banyak permintaan. Coba sebentar lagi.',
      ApiErrorCode.internal => 'Terjadi gangguan di server.',
      ApiErrorCode.network => 'Koneksi jaringan bermasalah.',
      ApiErrorCode.unknown => 'Terjadi kesalahan tidak terduga.',
    };
  }

  @override
  String toString() => 'ApiException($code, status=$statusCode, message=$message)';
}
