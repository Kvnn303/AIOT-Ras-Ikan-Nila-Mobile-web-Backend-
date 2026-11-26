// ── Pond providers ────────────────────────────────────────────────────────────
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../pond/data/pond_model.dart';

final pondListProvider = FutureProvider.autoDispose<List<PondModel>>((ref) {
  final repo = ref.watch(pondRepositoryProvider);
  return repo.listPonds();
});
