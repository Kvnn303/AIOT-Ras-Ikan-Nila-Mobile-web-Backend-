import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aiot_ras_mobile/core/widgets/status_chip.dart';
import 'package:aiot_ras_mobile/core/widgets/loading_button.dart';

import '../../../core/constants/sensor_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/search_debouncer.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../data/admin_threshold_model.dart';
import '../providers/admin_threshold_providers.dart';
import 'admin_access_denied_screen.dart';

class AdminThresholdsScreen extends ConsumerWidget {
  const AdminThresholdsScreen({
    super.key,
    this.searchDebounceDuration = const Duration(milliseconds: 300),
  });

  final Duration searchDebounceDuration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider).user?.role != 'admin') {
      return const AdminAccessDeniedScreen();
    }

    final thresholds = ref.watch(adminThresholdListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Ambang Batas')),
      body: AppPage(
        child: thresholds.when(
          loading: () => const _ThresholdLoading(),
          error: (error, _) => _ThresholdError(
            error: error,
            onRetry: () => ref.invalidate(adminThresholdListProvider),
          ),
          data: (items) => _ThresholdList(
            items: items,
            searchDebounceDuration: searchDebounceDuration,
            onEdit: (parameter, threshold) => _openEditor(
              context,
              ref,
              parameter: parameter,
              threshold: threshold,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    required SensorMeta parameter,
    required AdminThreshold? threshold,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final editorKey = GlobalKey<_ThresholdEditorDialogState>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _ThresholdEditorDialog(
        key: editorKey,
        parameter: parameter,
        threshold: threshold,
        onSave: (values) async {
          editorKey.currentState?._setSaving(false);
          final confirmed = await showDialog<bool>(
            context: dialogContext,
            builder: (confirmContext) => AlertDialog(
              title: const Text('Terapkan ambang batas?'),
              content: const Text(
                'Perubahan ini berlaku untuk semua kolam dan dapat mengubah '
                'status Normal, Waspada, atau Bahaya.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(confirmContext, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  key: const Key('threshold-confirm-save'),
                  onPressed: () => Navigator.pop(confirmContext, true),
                  child: const Text('Simpan'),
                ),
              ],
            ),
          );
          if (confirmed != true ||
              !dialogContext.mounted ||
              !context.mounted) {
            return;
          }
          editorKey.currentState?._setSaving(true);
          try {
            final repository = ref.read(adminThresholdRepositoryProvider);
            if (threshold == null) {
              await repository.createThreshold(
                parameter: parameter.key,
                normalMin: values['normal_min'],
                normalMax: values['normal_max'],
                dangerMin: values['danger_min'],
                dangerMax: values['danger_max'],
              );
            } else {
              await repository.updateThreshold(
                parameter: parameter.key,
                normalMin: values['normal_min'],
                normalMax: values['normal_max'],
                dangerMin: values['danger_min'],
                dangerMax: values['danger_max'],
              );
            }
            if (!dialogContext.mounted || !context.mounted) return;
            ref.invalidate(adminThresholdListProvider);
            Navigator.pop(dialogContext);
            messenger.showSnackBar(
              const SnackBar(
                content: Text('Ambang batas berhasil diperbarui.'),
              ),
            );
          } on ValidationException catch (error) {
            if (dialogContext.mounted) {
              editorKey.currentState?._setServerErrors(error.errors ?? const {});
            }
          } on AppException catch (error) {
            if (dialogContext.mounted) {
              editorKey.currentState?._setGeneralError(error.message);
            }
          } catch (_) {
            if (dialogContext.mounted) {
              editorKey.currentState?._setGeneralError(
                'Ambang batas tidak dapat disimpan. Coba lagi.',
              );
            }
          }
        },
      ),
    );
  }
}

class _ThresholdList extends StatefulWidget {
  const _ThresholdList({
    required this.items,
    required this.onEdit,
    required this.searchDebounceDuration,
  });

  final List<AdminThreshold> items;
  final void Function(SensorMeta parameter, AdminThreshold? threshold) onEdit;
  final Duration searchDebounceDuration;

  @override
  State<_ThresholdList> createState() => _ThresholdListState();
}

class _ThresholdListState extends State<_ThresholdList> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  late final SearchDebouncer _searchDebouncer = SearchDebouncer(
    duration: widget.searchDebounceDuration,
    onValue: (value) {
      if (mounted) setState(() => _query = value);
    },
  );

  @override
  void dispose() {
    _searchDebouncer.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final byParameter = {for (final item in widget.items) item.parameter: item};
    final parameters = SensorConstants.parameters.where((parameter) {
      return _query.isEmpty ||
          parameter.label.toLowerCase().contains(_query) ||
          parameter.key.toLowerCase().contains(_query);
    });
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            key: const Key('admin-threshold-search'),
            controller: _searchController,
            onChanged: _searchDebouncer.schedule,
            decoration: const InputDecoration(
              labelText: 'Cari parameter',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              try {
                await ProviderScope.containerOf(context)
                    .refresh(adminThresholdListProvider.future);
              } catch (_) {
                // Galat tetap ditampilkan oleh AsyncValue pada layar.
              }
            },
            child: ListView(
              key: const Key('admin-threshold-list'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Berlaku untuk semua kolam'),
                  ),
                ),
                for (final parameter in parameters)
                  _ThresholdCard(
                    key: Key('admin-threshold-card-${parameter.key}'),
                    parameter: parameter,
                    threshold: byParameter[parameter.key],
                    onEdit: () => widget.onEdit(parameter, byParameter[parameter.key]),
                  ),
                if (!parameters.any((_) => true) && _query.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Tidak ada parameter yang sesuai.'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ThresholdCard extends StatelessWidget {
  const _ThresholdCard({
    super.key,
    required this.parameter,
    required this.threshold,
    required this.onEdit,
  });

  final SensorMeta parameter;
  final AdminThreshold? threshold;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final unit = threshold?.unit ?? parameter.unit;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(parameter.icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    threshold?.label ?? parameter.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  key: Key('admin-threshold-edit-${parameter.key}'),
                  tooltip: 'Ubah ambang ${parameter.label}',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _RangeRow(
              level: 'normal',
              label: 'Normal',
              range: _range(threshold?.normalMin, threshold?.normalMax, unit),
            ),
            _RangeRow(
              level: 'warning',
              label: 'Waspada',
              range: _warningRange(threshold, unit),
            ),
            _RangeRow(
              level: 'danger',
              label: 'Bahaya',
              range: _dangerRange(threshold, unit),
            ),
          ],
        ),
      ),
    );
  }
}

class _RangeRow extends StatelessWidget {
  const _RangeRow({required this.level, required this.label, required this.range});

  final String level;
  final String label;
  final String range;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(width: 106, child: StatusChip(level: level)),
        const SizedBox(width: 8),
        Expanded(child: Text('$label: $range')),
      ],
    ),
  );
}

class _ThresholdLoading extends StatelessWidget {
  const _ThresholdLoading();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Card(child: ListTile(title: Text('Berlaku untuk semua kolam'))),
      for (final parameter in SensorConstants.parameters)
        Card(
          key: Key('admin-threshold-skeleton-${parameter.key}'),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 150, height: 18),
                SizedBox(height: 12),
                SkeletonBox(width: 220),
                SizedBox(height: 8),
                SkeletonBox(width: 190),
                SizedBox(height: 8),
                SkeletonBox(width: 205),
              ],
            ),
          ),
        ),
    ],
  );
}

class _ThresholdError extends StatelessWidget {
  const _ThresholdError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final e = error;
    final text = e is AppException
        ? e.message
        : 'Terjadi kesalahan. Coba lagi.';
    return ListView(
      key: const Key('admin-threshold-error'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 80),
        Icon(Icons.cloud_off_outlined, color: Theme.of(context).colorScheme.error, size: 48),
        const SizedBox(height: 16),
        Text(text, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Center(
          child: FilledButton.icon(
            key: const Key('admin-threshold-retry'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ),
      ],
    );
  }
}

class _ThresholdEditorDialog extends StatefulWidget {
  const _ThresholdEditorDialog({
    super.key,
    required this.parameter,
    required this.threshold,
    required this.onSave,
  });

  final SensorMeta parameter;
  final AdminThreshold? threshold;
  final Future<void> Function(Map<String, double?> values) onSave;

  @override
  State<_ThresholdEditorDialog> createState() => _ThresholdEditorDialogState();
}

class _ThresholdEditorDialogState extends State<_ThresholdEditorDialog> {
  final Map<String, String> _errors = {};
  late final Map<String, TextEditingController> _controllers;
  String? _generalError;
  bool _saving = false;

  static const _fields = <String, String>{
    'normal_min': 'Batas normal bawah',
    'normal_max': 'Batas normal atas',
    'danger_min': 'Batas bahaya bawah',
    'danger_max': 'Batas bahaya atas',
  };

  @override
  void initState() {
    super.initState();
    final threshold = widget.threshold;
    _controllers = {
      'normal_min': TextEditingController(text: _number(threshold?.normalMin)),
      'normal_max': TextEditingController(text: _number(threshold?.normalMax)),
      'danger_min': TextEditingController(text: _number(threshold?.dangerMin)),
      'danger_max': TextEditingController(text: _number(threshold?.dangerMax)),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _parse(String key) {
    final text = _controllers[key]!.text.trim().replaceAll(',', '.');
    return text.isEmpty ? null : double.tryParse(text);
  }

  Map<String, double?> _values() => {
    for (final key in _fields.keys) key: _parse(key),
  };

  bool get _changed {
    final values = _values();
    final old = widget.threshold;
    for (final key in _fields.keys) {
      if (_controllers[key]!.text.trim().isNotEmpty && values[key] == null) {
        return true;
      }
    }
    return values['normal_min'] != old?.normalMin ||
        values['normal_max'] != old?.normalMax ||
        values['danger_min'] != old?.dangerMin ||
        values['danger_max'] != old?.dangerMax;
  }

  void _setServerErrors(Map<String, List<String>> errors) {
    if (!mounted) return;
    setState(() {
      _errors.clear();
      for (final entry in errors.entries) {
        if (entry.value.isNotEmpty) _errors[entry.key] = entry.value.first;
      }
      _generalError = null;
      _saving = false;
    });
  }

  void _setGeneralError(String message) {
    if (!mounted) return;
    setState(() {
      _generalError = message;
      _saving = false;
    });
  }

  void _setSaving(bool saving) {
    if (!mounted) return;
    setState(() => _saving = saving);
  }

  Future<void> _submit() async {
    final values = _values();
    final nextErrors = <String, String>{};
    for (final key in _fields.keys) {
      final text = _controllers[key]!.text.trim();
      if (text.isNotEmpty && values[key] == null) {
        nextErrors[key] = 'Masukkan angka yang valid.';
      }
    }
    final normalMin = values['normal_min'];
    final normalMax = values['normal_max'];
    final dangerMin = values['danger_min'];
    final dangerMax = values['danger_max'];
    if (normalMin != null && normalMax != null && normalMin >= normalMax) {
      nextErrors['normal_min'] = 'Batas normal bawah harus kurang dari batas normal atas.';
    }
    if (dangerMin != null && normalMin != null && dangerMin >= normalMin) {
      nextErrors['danger_min'] = 'Batas bahaya bawah harus kurang dari batas normal bawah.';
    }
    if (normalMax != null && dangerMax != null && normalMax >= dangerMax) {
      nextErrors['danger_max'] = 'Batas bahaya atas harus lebih dari batas normal atas.';
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(nextErrors);
      _generalError = null;
    });
    if (nextErrors.isNotEmpty || !_changed) return;
    setState(() => _saving = true);
    await widget.onSave(values);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Ubah ambang ${widget.parameter.label}'),
    content: SizedBox(
      width: 360,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in _fields.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  key: Key('threshold-${entry.key.replaceAll('_', '-')}-${widget.parameter.key}'),
                  controller: _controllers[entry.key],
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: InputDecoration(
                    labelText: '${entry.value} (${widget.parameter.unit})',
                    errorText: _errors[entry.key],
                  ),
                  onChanged: (_) => setState(() {
                    _errors.remove(entry.key);
                    _generalError = null;
                  }),
                ),
              ),
            if (_generalError != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _generalError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      LoadingButton(
        key: Key('threshold-save-${widget.parameter.key}'),
        onPressed: !_changed || _saving ? null : _submit,
        loading: _saving,
        label: 'Simpan',
      ),
    ],
  );
}

String _number(double? value) => value?.toString() ?? '';

String _range(double? min, double? max, String unit) {
  if (min == null || max == null) return 'Belum dikonfigurasi';
  return '${_number(min)}–${_number(max)} $unit';
}

String _warningRange(AdminThreshold? threshold, String unit) {
  if (threshold == null ||
      threshold.dangerMin == null ||
      threshold.normalMin == null ||
      threshold.normalMax == null ||
      threshold.dangerMax == null) {
    return 'Belum dikonfigurasi';
  }
  return '${_number(threshold.dangerMin)}–${_number(threshold.normalMin)} dan '
      '${_number(threshold.normalMax)}–${_number(threshold.dangerMax)} $unit';
}

String _dangerRange(AdminThreshold? threshold, String unit) {
  if (threshold == null || threshold.dangerMin == null || threshold.dangerMax == null) {
    return 'Belum dikonfigurasi';
  }
  return '< ${_number(threshold.dangerMin)} atau > ${_number(threshold.dangerMax)} $unit';
}
