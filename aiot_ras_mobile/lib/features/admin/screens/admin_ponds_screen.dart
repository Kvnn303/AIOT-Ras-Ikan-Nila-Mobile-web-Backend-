import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/constants/app_motion.dart';
import '../../../core/widgets/loading_button.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/search_debouncer.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../theme/app_theme.dart';
import '../../pond/data/pond_model.dart';
import '../providers/admin_pond_providers.dart';
import 'admin_access_denied_screen.dart';

enum _PondFilter { all, active, inactive }

class AdminPondsScreen extends ConsumerStatefulWidget {
  const AdminPondsScreen({
    super.key,
    this.searchDebounceDuration = const Duration(milliseconds: 300),
  });

  final Duration searchDebounceDuration;

  @override
  ConsumerState<AdminPondsScreen> createState() => _AdminPondsScreenState();
}

class _AdminPondsScreenState extends ConsumerState<AdminPondsScreen> {
  final TextEditingController _searchController = TextEditingController();
  _PondFilter _filter = _PondFilter.all;
  String _query = '';
  final Set<int> _updatingIds = {};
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

    final ponds = ref.watch(adminPondListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kolam')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('admin-pond-add'),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah kolam'),
      ),
      body: AppPage(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                key: const Key('admin-pond-search'),
                controller: _searchController,
                onChanged: _searchDebouncer.schedule,
                decoration: InputDecoration(
                  labelText: 'Cari kolam',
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
                  _filterChip('Semua', _PondFilter.all),
                  _filterChip('Aktif', _PondFilter.active),
                  _filterChip('Nonaktif', _PondFilter.inactive),
                ],
              ),
            ),
            Expanded(child: ponds.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => RefreshIndicator(
                onRefresh: () async {
                  try {
                    await ref
                        .refresh(adminPondListProvider.future)
                        .then<void>((_) {});
                  } catch (_) {
                    // FutureProvider menyimpan galat dan layar ini menampilkannya.
                  }
                },
                child: _errorList(error),
              ),
              data: (items) => _pondList(items),
            )),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, _PondFilter filter) => ChoiceChip(
    key: Key('pond-filter-${filter.name}'),
    label: Text(label),
    selected: _filter == filter,
    onSelected: (_) => setState(() => _filter = filter),
  );

  Widget _errorList(Object error) {
    final message = error is AppException
        ? error.message
        : 'Tidak dapat memuat daftar kolam.';
    return ListView(
      key: const Key('admin-pond-error'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 64),
        Icon(Icons.cloud_off_outlined, size: 56, color: context.tokens.offlineColor),
        const SizedBox(height: 16),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Center(
          child: FilledButton.icon(
            onPressed: () => ref.invalidate(adminPondListProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          ),
        ),
      ],
    );
  }

  Widget _pondList(List<PondModel> ponds) {
    final filtered = ponds.where((pond) {
      final active = _optimisticActive[pond.id] ?? pond.isActive;
      final matchesText = pond.name.toLowerCase().contains(_query) ||
          pond.location.toLowerCase().contains(_query);
      final matchesStatus = switch (_filter) {
        _PondFilter.all => true,
        _PondFilter.active => active,
        _PondFilter.inactive => !active,
      };
      return matchesText && matchesStatus;
    }).toList();

    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminPondListProvider.future),
      child: filtered.isEmpty
          ? ListView(
              key: const Key('admin-pond-empty'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 64),
                Icon(Icons.water_outlined, size: 56, color: context.tokens.muted),
                const SizedBox(height: 16),
                Text(
                  ponds.isEmpty ? 'Belum ada kolam.' : 'Kolam tidak ditemukan.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _PondCard(
                pond: filtered[index],
                isActive: _optimisticActive[filtered[index].id] ?? filtered[index].isActive,
                isUpdating: _updatingIds.contains(filtered[index].id),
                onEdit: () => _openForm(filtered[index]),
                onDelete: () => _confirmDelete(filtered[index]),
                onActiveChanged: (value) => _setActive(filtered[index], value),
              ),
            ),
    );
  }

  Future<void> _openForm([PondModel? pond]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _PondFormDialog(
        pond: pond,
        onSave: (name, location, active) async {
          final repository = ref.read(adminPondRepositoryProvider);
          if (pond == null) {
            await repository.createPond(
              name: name,
              location: location,
              isActive: active,
            );
          } else {
            await repository.updatePond(
              id: pond.id,
              name: name,
              location: location,
              isActive: active,
            );
          }
        },
      ),
    );
    if (saved == true && mounted) {
      ref.invalidate(adminPondListProvider);
      _showMessage(pond == null ? 'Kolam berhasil ditambahkan.' : 'Kolam berhasil diperbarui.');
    }
  }

  Future<void> _setActive(PondModel pond, bool active) async {
    if (!_updatingIds.add(pond.id)) return;
    setState(() => _optimisticActive[pond.id] = active);
    try {
      await ref.read(adminPondRepositoryProvider).updatePond(
            id: pond.id,
            name: pond.name,
            location: pond.location,
            isActive: active,
          );
      ref.invalidate(adminPondListProvider);
      _optimisticActive.remove(pond.id);
      _showMessage(active ? 'Kolam diaktifkan.' : 'Kolam dinonaktifkan.');
    } on AppException catch (error) {
      _optimisticActive.remove(pond.id);
      _showMessage(_friendlyMessage(error));
    } catch (_) {
      _optimisticActive.remove(pond.id);
      _showMessage('Tidak dapat memperbarui status kolam.');
    } finally {
      _updatingIds.remove(pond.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _confirmDelete(PondModel pond) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus kolam?'),
        content: Text('Kolam "${pond.name}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('pond-delete-confirm'),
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
      await ref.read(adminPondRepositoryProvider).deletePond(pond.id);
      ref.invalidate(adminPondListProvider);
      _showMessage('Kolam berhasil dihapus.');
    } on AppException catch (error) {
      _showMessage(_friendlyMessage(error));
    } catch (_) {
      _showMessage('Tidak dapat menghapus kolam.');
    }
  }

  String _friendlyMessage(AppException error) {
    if (error is ValidationException) {
      final messages = error.errors?.values.expand((items) => items);
      if (messages != null && messages.isNotEmpty) return messages.first;
    }
    return error.message;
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

class _PondCard extends StatelessWidget {
  const _PondCard({
    required this.pond,
    required this.isActive,
    required this.isUpdating,
    required this.onEdit,
    required this.onDelete,
    required this.onActiveChanged,
  });

  final PondModel pond;
  final bool isActive;
  final bool isUpdating;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onActiveChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final statusColor = isActive ? tokens.normalColor : tokens.offlineColor;
    final statusBackground = isActive ? tokens.normalContainer : tokens.offlineContainer;
    final statusOn = isActive ? tokens.normalOn : tokens.offlineOn;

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
                    pond.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusBackground,
                    borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isActive ? Icons.check_circle_outline : Icons.pause_circle_outline,
                        size: 16,
                        color: statusOn,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isActive ? 'Aktif' : 'Nonaktif',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: statusOn),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(pond.location, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              key: Key('pond-toggle-${pond.id}'),
              contentPadding: EdgeInsets.zero,
              value: isActive,
              onChanged: isUpdating ? null : onActiveChanged,
              title: Text(
                isActive ? 'Kolam aktif' : 'Kolam nonaktif',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: statusColor),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  key: Key('pond-edit-${pond.id}'),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusButton),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  key: Key('pond-delete-${pond.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: Theme.of(context).colorScheme.error,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusButton),
                    ),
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

class _PondFormDialog extends StatefulWidget {
  const _PondFormDialog({required this.pond, required this.onSave});

  final PondModel? pond;
  final Future<void> Function(String name, String location, bool active) onSave;

  @override
  State<_PondFormDialog> createState() => _PondFormDialogState();
}

class _PondFormDialogState extends State<_PondFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _locationController;
  late bool _isActive;
  bool _saving = false;
  Map<String, List<String>> _serverErrors = {};

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.pond?.name ?? '');
    _locationController = TextEditingController(text: widget.pond?.location ?? '');
    _isActive = widget.pond?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  String? _validate(String key, String? value, String requiredMessage) {
    final fieldErrors = _serverErrors[key];
    final serverMessage =
        fieldErrors != null && fieldErrors.isNotEmpty ? fieldErrors.first : null;
    if (serverMessage != null) return serverMessage;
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
      await widget.onSave(
        _nameController.text.trim(),
        _locationController.text.trim(),
        _isActive,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ValidationException catch (error) {
      if (!mounted) return;
      setState(() => _serverErrors = error.errors ?? {});
      _formKey.currentState?.validate();
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat menyimpan kolam.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.pond == null ? 'Tambah kolam' : 'Ubah kolam'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('pond-name-field'),
                controller: _nameController,
                enabled: !_saving,
                decoration: const InputDecoration(labelText: 'Nama kolam'),
                validator: (value) => _validate(
                  'name',
                  value,
                  'Nama kolam wajib diisi.',
                ),
                onChanged: (_) => setState(() => _serverErrors.remove('name')),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('pond-location-field'),
                controller: _locationController,
                enabled: !_saving,
                decoration: const InputDecoration(labelText: 'Lokasi'),
                validator: (value) => _validate(
                  'location',
                  value,
                  'Lokasi wajib diisi.',
                ),
                onChanged: (_) => setState(() => _serverErrors.remove('location')),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _isActive,
                onChanged: _saving ? null : (value) => setState(() => _isActive = value),
                title: const Text('Kolam aktif'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          child: const Text('Batal'),
        ),
        LoadingButton(
          key: const Key('pond-save'),
          onPressed: _saving ? null : _submit,
          loading: _saving,
          label: 'Simpan',
        ),
      ],
    );
  }
}
