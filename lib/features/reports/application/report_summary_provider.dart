import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_session_notifier.dart';
import '../data/report_models.dart';
import '../data/report_repository.dart';

final currentMonthSummaryProvider =
    FutureProvider<ReportSummaryModel>((ref) async {
  final userId = ref.watch(authSessionProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Unauthenticated');
  }
  return ref.read(reportRepositoryProvider).getSummary();
});

class ReportQueryParams {
  const ReportQueryParams({this.from, this.to});
  final DateTime? from;
  final DateTime? to;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReportQueryParams &&
          runtimeType == other.runtimeType &&
          from == other.from &&
          to == other.to;

  @override
  int get hashCode => from.hashCode ^ to.hashCode;
}

final reportSummaryByDateProvider =
    FutureProvider.family<ReportSummaryModel, ReportQueryParams>((ref, params) async {
  final userId = ref.watch(authSessionProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Unauthenticated');
  }
  return ref.read(reportRepositoryProvider).getSummary(
        from: params.from,
        to: params.to,
      );
});
