import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/constants/app_motion.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/widgets/loading_button.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/search_debouncer.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../../theme/app_theme.dart';
import '../../pond/data/pond_model.dart';
import '../data/admin_device_model.dart';
import '../providers/admin_device_providers.dart';
import '../providers/admin_pond_providers.dart';
import 'admin_access_denied_screen.dart';

enum _DeviceFilter { all, active, inactive }

class AdminDevicesScreen extends ConsumerStatefulWidget {
  const AdminDevicesScreen({
    super.key,
    this.searchDebounceDuration = const Duration(milliseconds: 300),
  });

  final Duration searchDebounceDuration;

  @override
  ConsumerState<AdminDevicesScreen> createState() => _AdminDevicesScreenState();
}

class _AdminDevicesScreenState extends ConsumerState<AdminDevicesScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _DeviceFilter _filter = _DeviceFilter.all;
  final Set<int> _busyIds = {};
  final Map<int, bool> _optimisticActive = {};
  late final SearchDebouncer _searchDebouncer;

  @override
  void initState() {
    super.initState();
    _searchDebouncer = SearchDebouncer(
      duration: widget.searchDebounceDuration,
      onValue: (value) {
        if (mounted) setState(() => _query = value);
      },
    );
  }

  @override
  void dispose() {
    _searchDebouncer.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(authProvider).user?.role != 'admin') {
      return const AdminAccessDeniedScreen();
    }

    final devices = ref.watch(adminDeviceListProvider);
    final ponds =
        ref.watch(adminPondListProvider).asData?.value ?? const <PondModel>[];
    final pondNames = {for (final pond in ponds) pond.id: pond.name};

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Perangkat')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('admin-device-add'),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah perangkat'),
      ),
      body: AppPage(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                key: const Key('admin-device-search'),
                controller: _searchController,
                onChanged: _searchDebouncer.schedule,
                decoration: InputDecoration(
                  labelText: 'Cari perangkat',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            _searchDebouncer.dispose();
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusButton),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _filterChip('Semua', _DeviceFilter.all),
                  _filterChip('Aktif', _DeviceFilter.active),
                  _filterChip('Nonaktif', _DeviceFilter.inactive),
                ],
              ),
            ),
            Expanded(
              child: devices.when(
                loading: () => ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: 3,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, _) => const _DeviceSkeleton(),
                ),
                error: (error, _) => _errorList(error),
                data: (items) => _deviceList(items, pondNames),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, _DeviceFilter filter) => ChoiceChip(
    key: Key('device-filter-${filter.name}'),
    label: Text(label),
    selected: _filter == filter,
    onSelected: (_) => setState(() => _filter = filter),
  );

  Widget _errorList(Object error) {
    final message = error is AppException
        ? error.message
        : 'Tidak dapat memuat daftar perangkat.';
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        key: const Key('admin-device-error'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 64),
          Icon(
            Icons.cloud_off_outlined,
            size: 56,
            color: context.tokens.offlineColor,
          ),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              key: const Key('admin-device-retry'),
              onPressed: () => ref.invalidate(adminDeviceListProvider),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _deviceList(List<AdminDevice> devices, Map<int, String> pondNames) {
    final filtered = devices.where((device) {
      final active = _optimisticActive[device.id] ?? device.isActive;
      final matchesText = device.name.toLowerCase().contains(_query) ||
          (pondNames[device.pondId] ?? '').toLowerCase().contains(_query);
      final matchesStatus = switch (_filter) {
        _DeviceFilter.all => true,
        _DeviceFilter.active => active,
        _DeviceFilter.inactive => !active,
      };
      return matchesText && matchesStatus;
    }).toList();

    return RefreshIndicator(
      onRefresh: _refresh,
      child: filtered.isEmpty
          ? ListView(
              key: const Key('admin-device-empty'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 64),
                Icon(
                  Icons.sensors_off_outlined,
                  size: 56,
                  color: context.tokens.muted,
                ),
                const SizedBox(height: 16),
                Text(
                  devices.isEmpty ? 'Belum ada perangkat.' : 'Perangkat tidak ditemukan.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final device = filtered[index];
                return _DeviceCard(
                  device: device,
                  isActive: _optimisticActive[device.id] ?? device.isActive,
                  pondName: pondNames[device.pondId] ?? 'Kolam #${device.pondId}',
                  busy: _busyIds.contains(device.id),
                  onEdit: () => _openForm(device),
                  onDelete: () => _confirmDelete(device),
                  onToggle: (value) => _setActive(device, value),
                  onRotate: () => _confirmRotate(device),
                );
              },
            ),
    );
  }

  Future<void> _refresh() async {
    try {
      await ref
          .refresh(adminDeviceListProvider.future)
          .then<void>((_) {});
    } catch (_) {
      // FutureProvider menyimpan galat dan layar menampilkannya.
    }
  }

  Future<void> _openForm([AdminDevice? device]) async {
    final ponds = await ref.read(adminPondListProvider.future).catchError(
      (_) => <PondModel>[],
    );
    if (!mounted) return;
    final saved = await showDialog<CreatedAdminDevice>(
      context: context,
      builder: (_) => _DeviceFormDialog(
        device: device,
        ponds: ponds,
        onSave: (pondId, name, active) async {
          final repository = ref.read(adminDeviceRepositoryProvider);
          if (device == null) {
            return repository.createDevice(
              pondId: pondId,
              name: name,
              isActive: active,
            );
          }
          final updated = await repository.updateDevice(
            id: device.id,
            pondId: pondId,
            name: name,
            isActive: active,
          );
          return CreatedAdminDevice(device: updated);
        },
      ),
    );
    if (!mounted || saved == null) return;
    ref.invalidate(adminDeviceListProvider);
    _showMessage(
      device == null
          ? 'Perangkat berhasil ditambahkan.'
          : 'Perangkat berhasil diperbarui.',
    );
    final key = saved.plainApiKey;
    if (device == null && key != null && key.isNotEmpty) {
      await _showOneTimeKey(key);
    }
  }

  Future<void> _setActive(AdminDevice device, bool active) async {
    if (!_busyIds.add(device.id)) return;
    if (!active) unawaited(AppHaptics.mediumImpact());
    setState(() => _optimisticActive[device.id] = active);
    try {
      await ref.read(adminDeviceRepositoryProvider).setActive(device, active);
      if (mounted) {
        _optimisticActive.remove(device.id);
        ref.invalidate(adminDeviceListProvider);
        _showMessage(
          active ? 'Perangkat diaktifkan.' : 'Perangkat dinonaktifkan.',
        );
      }
    } on AppException catch (error) {
      _optimisticActive.remove(device.id);
      _showMessage(error.message);
    } catch (_) {
      _optimisticActive.remove(device.id);
      _showMessage('Tidak dapat memperbarui status perangkat.');
    } finally {
      _busyIds.remove(device.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _confirmDelete(AdminDevice device) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus perangkat?'),
        content: Text('Hapus perangkat "${device.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: Key('device-delete-confirm'),
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    unawaited(AppHaptics.mediumImpact());
    try {
      await ref.read(adminDeviceRepositoryProvider).deleteDevice(device.id);
      if (mounted) {
        ref.invalidate(adminDeviceListProvider);
        _showMessage('Perangkat berhasil dihapus.');
      }
    } on AppException catch (error) {
      _showMessage(
        error is ValidationException
            ? (error.serverMessage ?? _firstValidationMessage(error))
            : error.message,
      );
    } catch (_) {
      _showMessage('Tidak dapat menghapus perangkat.');
    }
  }

  String _firstValidationMessage(ValidationException error) {
    final messages = error.errors?.values.expand((items) => items);
    return messages != null && messages.isNotEmpty
        ? messages.first
        : error.message;
  }

  Future<void> _confirmRotate(AdminDevice device) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rotasi kunci perangkat?'),
        content: Text(
          'Kunci lama untuk "${device.name}" tidak akan berlaku lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: Key('device-rotate-confirm'),
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            child: const Text('Rotasi kunci'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    unawaited(AppHaptics.mediumImpact());
    if (!_busyIds.add(device.id)) return;
    setState(() {});
    try {
      final key = await ref
          .read(adminDeviceRepositoryProvider)
          .rotateKey(device.id);
      if (mounted) await _showOneTimeKey(key);
    } on AppException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Tidak dapat merotasi kunci perangkat.');
    } finally {
      _busyIds.remove(device.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _showOneTimeKey(String key) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Simpan kunci perangkat'),
        content: SelectableText(key),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.maybeOf(context);
              await Clipboard.setData(ClipboardData(text: key));
              if (messenger?.mounted ?? false) {
                messenger!.showSnackBar(
                  const SnackBar(content: Text('Kunci disalin.')),
                );
              }
            },
            icon: const Icon(Icons.copy),
            label: const Text('Salin'),
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          ),
          FilledButton(
            key: const Key('device-key-close'),
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.info_outline, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.isActive,
    required this.pondName,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
    required this.onRotate,
  });

  final AdminDevice device;
  final bool isActive;
  final String pondName;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRotate;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final activeColor = isActive
        ? context.tokens.normalOn
        : context.tokens.offlineColor;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    device.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Icon(
                  isActive
                      ? Icons.check_circle_outline
                      : Icons.pause_circle_outline,
                  color: activeColor,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  isActive ? 'Aktif' : 'Nonaktif',
                  key: Key('device-status-${device.id}'),
                  style: TextStyle(color: activeColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(pondName, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  device.isOnline ? Icons.wifi : Icons.wifi_off,
                  size: 16,
                  color: device.isOnline
                      ? context.tokens.normalOn
                      : context.tokens.offlineColor,
                ),
                const SizedBox(width: 6),
                Text(device.isOnline ? 'Online' : 'Offline'),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              device.lastSeenAt == null
                  ? 'Belum pernah terlihat'
                  : 'Terakhir terlihat ${DateFormatter.formatDateTime(device.lastSeenAt)} WIB',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            SwitchListTile.adaptive(
              key: Key('device-toggle-${device.id}'),
              contentPadding: EdgeInsets.zero,
              value: isActive,
              onChanged: busy ? null : onToggle,
              title: Text(isActive ? 'Perangkat aktif' : 'Perangkat nonaktif'),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  key: Key('device-edit-${device.id}'),
                  onPressed: busy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
                OutlinedButton.icon(
                  key: Key('device-delete-${device.id}'),
                  onPressed: busy ? null : onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: colors.error,
                  ),
                ),
                OutlinedButton.icon(
                  key: Key('device-rotate-${device.id}'),
                  onPressed: busy ? null : onRotate,
                  icon: const Icon(Icons.key_outlined),
                  label: const Text('Rotasi kunci'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceSkeleton extends StatelessWidget {
  const _DeviceSkeleton();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(width: 180, height: 18),
          const SizedBox(height: 16),
          Container(width: 160, height: 16, color: context.tokens.surfaceAlt),
          const SizedBox(height: 12),
          Container(width: 110, height: 12, color: context.tokens.surfaceAlt),
          const SizedBox(height: 24),
        ],
      ),
    ),
  );
}

class _DeviceFormDialog extends StatefulWidget {
  const _DeviceFormDialog({
    required this.device,
    required this.ponds,
    required this.onSave,
  });

  final AdminDevice? device;
  final List<PondModel> ponds;
  final Future<CreatedAdminDevice> Function(
    int pondId,
    String name,
    bool active,
  ) onSave;

  @override
  State<_DeviceFormDialog> createState() => _DeviceFormDialogState();
}

class _DeviceFormDialogState extends State<_DeviceFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  int? _pondId;
  bool _active = true;
  bool _saving = false;
  Map<String, List<String>> _serverErrors = {};

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.device?.name ?? '');
    _pondId = widget.device?.pondId;
    _active = widget.device?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? _fieldError(String field, String? value, String requiredMessage) {
    final server = _serverErrors[field];
    if (server != null && server.isNotEmpty) return server.first;
    if (value == null || value.trim().isEmpty) return requiredMessage;
    return null;
  }

  Future<void> _submit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _serverErrors = {};
    });
    try {
      final result = await widget.onSave(
        _pondId!,
        _nameController.text.trim(),
        _active,
      );
      if (mounted) Navigator.of(context).pop(result);
    } on ValidationException catch (error) {
      if (!mounted) return;
      setState(() => _serverErrors = error.errors ?? {});
      _formKey.currentState?.validate();
    } on AppException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tidak dapat menyimpan perangkat.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.device == null ? 'Tambah perangkat' : 'Ubah perangkat'),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('device-name-field'),
              controller: _nameController,
              enabled: !_saving,
              decoration: const InputDecoration(labelText: 'Nama perangkat'),
              validator: (value) => _fieldError('name', value, 'Nama perangkat wajib diisi.'),
              onChanged: (_) => setState(() => _serverErrors.remove('name')),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: const Key('device-pond-field'),
              initialValue: _pondId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kolam'),
              items: widget.ponds
                  .map(
                    (pond) => DropdownMenuItem(
                      value: pond.id,
                      child: Text(
                        pond.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _saving
                  ? null
                  : (value) => setState(() {
                      _pondId = value;
                      _serverErrors.remove('pond_id');
                    }),
              validator: (value) {
                final errors = _serverErrors['pond_id'];
                if (errors != null && errors.isNotEmpty) return errors.first;
                return value == null ? 'Pilih kolam.' : null;
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _active,
              onChanged: _saving ? null : (value) => setState(() => _active = value),
              title: const Text('Perangkat aktif'),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), style: TextButton.styleFrom(minimumSize: const Size(64, 48)), child: const Text('Batal')),
      LoadingButton(
        key: const Key('device-save'),
        onPressed: _submit,
        loading: _saving,
        label: 'Simpan',
      ),
    ],
  );
}
