import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../pond/data/pond_model.dart';
import '../data/admin_pond_repository.dart';

final adminPondRepositoryProvider = Provider<AdminPondRepository>((ref) {
  return AdminPondRepositoryImpl(ref.watch(apiClientProvider));
});

final adminPondListProvider = FutureProvider.autoDispose<List<PondModel>>(
  (ref) => ref.watch(adminPondRepositoryProvider).listPonds(),
  retry: (retryCount, error) => null,
);
