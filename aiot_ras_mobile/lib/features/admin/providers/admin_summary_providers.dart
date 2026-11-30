import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../data/admin_summary_model.dart';
import '../data/admin_summary_repository.dart';

final adminSummaryRepositoryProvider = Provider<AdminSummaryRepository>((ref) {
  if (AppConstants.useMock) return MockAdminSummaryRepository();
  return AdminSummaryRepositoryImpl(ref.watch(apiClientProvider));
});

final adminSummaryProvider = FutureProvider.autoDispose<AdminSummary>(
  (ref) => ref.watch(adminSummaryRepositoryProvider).getSummary(),
  retry: (retryCount, error) => null,
);
