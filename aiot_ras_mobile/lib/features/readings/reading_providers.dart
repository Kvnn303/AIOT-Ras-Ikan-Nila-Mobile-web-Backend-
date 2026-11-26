// ── Reading providers ─────────────────────────────────────────────────────────
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../readings/data/reading_model.dart';
import '../readings/data/threshold_model.dart';

final latestReadingProvider = FutureProvider.autoDispose
    .family<LatestReadingResponse, int>((ref, pondId) {
  return ref.watch(readingRepositoryProvider).getLatest(pondId);
});

final thresholdsProvider = FutureProvider.autoDispose<List<ThresholdModel>>((
  ref,
) {
  return ref.watch(readingRepositoryProvider).getThresholds();
});

class SeriesParams {
  const SeriesParams({
    required this.pondId,
    required this.parameter,
    required this.bucket,
    this.from,
    this.to,
  });
  final int pondId;
  final String parameter;
  final String bucket;
  final String? from;
  final String? to;

  @override
  bool operator ==(Object other) =>
      other is SeriesParams &&
      other.pondId == pondId &&
      other.parameter == parameter &&
      other.bucket == bucket &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode =>
      Object.hash(pondId, parameter, bucket, from, to);
}

final seriesProvider = FutureProvider.autoDispose
    .family<SeriesResponse, SeriesParams>((ref, params) {
  return ref.watch(readingRepositoryProvider).getSeries(
    params.pondId,
    parameter: params.parameter,
    bucket: params.bucket,
    from: params.from,
    to: params.to,
  );
});

class ReadingsPageParams {
  const ReadingsPageParams({
    required this.pondId,
    this.parameter,
    this.from,
    this.to,
    this.page = 1,
  });
  final int pondId;
  final String? parameter;
  final String? from;
  final String? to;
  final int page;

  @override
  bool operator ==(Object other) =>
      other is ReadingsPageParams &&
      other.pondId == pondId &&
      other.parameter == parameter &&
      other.from == from &&
      other.to == to &&
      other.page == page;

  @override
  int get hashCode => Object.hash(pondId, parameter, from, to, page);
}

final readingsPageProvider = FutureProvider.autoDispose.family<
    ({List<SensorReadingModel> data, int lastPage, int currentPage}),
    ReadingsPageParams>((ref, params) {
  return ref.watch(readingRepositoryProvider).getReadings(
    params.pondId,
    parameter: params.parameter,
    from: params.from,
    to: params.to,
    page: params.page,
  );
});
