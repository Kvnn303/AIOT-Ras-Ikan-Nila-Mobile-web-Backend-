// ── Alert providers ───────────────────────────────────────────────────────────
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../alerts/data/alert_model.dart';

class AlertFilter {
  const AlertFilter({this.activeOnly, this.pondId, this.page = 1});
  final bool? activeOnly;
  final int? pondId;
  final int page;

  @override
  bool operator ==(Object other) =>
      other is AlertFilter &&
      other.activeOnly == activeOnly &&
      other.pondId == pondId &&
      other.page == page;

  @override
  int get hashCode => Object.hash(activeOnly, pondId, page);
}

final alertsProvider = FutureProvider.autoDispose
    .family<
        ({List<AlertModel> data, int lastPage, int currentPage, int total}),
        AlertFilter>((ref, filter) {
  return ref.watch(alertRepositoryProvider).listAlerts(
    pondId: filter.pondId,
    activeOnly: filter.activeOnly,
    page: filter.page,
  );
});

/// Jumlah alert yang belum dibaca (badge tab).
final unreadAlertCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final result = await ref.watch(alertRepositoryProvider).listAlerts(
    activeOnly: true,
    perPage: 100,
  );
  return result.data.where((a) => a.isUnread).length;
});
