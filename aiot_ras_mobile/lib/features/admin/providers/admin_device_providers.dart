import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../data/admin_device_model.dart';
import '../data/admin_device_repository.dart';

final adminDeviceRepositoryProvider = Provider<AdminDeviceRepository>((ref) {
  return AdminDeviceRepositoryImpl(ref.watch(apiClientProvider));
});

final adminDeviceListProvider =
    FutureProvider.autoDispose<List<AdminDevice>>(
      (ref) => ref.watch(adminDeviceRepositoryProvider).listDevices(),
      retry: (retryCount, error) => null,
    );
