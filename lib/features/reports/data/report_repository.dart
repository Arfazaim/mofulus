import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/time/time_format.dart';
import 'report_models.dart';

class ReportRepository {
  const ReportRepository(this._dio);

  final Dio _dio;

  Future<ReportSummaryModel> getSummary({
    DateTime? from,
    DateTime? to,
    String currency = 'IDR',
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/reports/summary',
        queryParameters: {
          if (from != null) 'from': TimeFormat.toApiUtc(from),
          if (to != null) 'to': TimeFormat.toApiUtc(to),
          'currency': currency,
        },
      );
      return ReportSummaryModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }
}

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository(ref.watch(apiDioProvider));
});
