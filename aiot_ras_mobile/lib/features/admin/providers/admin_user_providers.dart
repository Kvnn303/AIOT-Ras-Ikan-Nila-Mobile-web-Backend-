import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../data/admin_user_model.dart';
import '../data/admin_user_repository.dart';

final adminUserRepositoryProvider = Provider<AdminUserRepository>((ref) {
  return AdminUserRepositoryImpl(ref.watch(apiClientProvider));
});

final adminUserListProvider = FutureProvider.autoDispose<List<AdminUser>>(
  (ref) => ref.watch(adminUserRepositoryProvider).listUsers(),
  retry: (retryCount, error) => null,
);
