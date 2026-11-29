import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../data/admin_threshold_model.dart';
import '../data/admin_threshold_repository.dart';

final adminThresholdRepositoryProvider = Provider<AdminThresholdRepository>((
  ref,
) {
  return AdminThresholdRepositoryImpl(ref.watch(apiClientProvider));
});

final adminThresholdListProvider =
    FutureProvider.autoDispose<List<AdminThreshold>>(
      (ref) => ref.watch(adminThresholdRepositoryProvider).listThresholds(),
      retry: (retryCount, error) => null,
    );
