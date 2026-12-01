import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/constants/app_motion.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/search_debouncer.dart';
import '../../../core/widgets/loading_button.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/role_chip.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../../../shared/widgets/status_banner.dart';
import '../../../theme/app_theme.dart';
import '../data/admin_user_model.dart';
import '../providers/admin_user_providers.dart';
import 'admin_access_denied_screen.dart';

enum _UserRoleFilter { all, admin, petugas }

enum _UserStatusFilter { all, active, inactive }

typedef _SaveAdminUser = Future<AdminUser> Function({
  required String name,
  required String email,
  required String? password,
  required String role,
  required bool isActive,
});

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({
    super.key,
    this.searchDebounceDuration = const Duration(milliseconds: 300),
  });

  final Duration searchDebounceDuration;

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _UserRoleFilter _roleFilter = _UserRoleFilter.all;
  _UserStatusFilter _statusFilter = _UserStatusFilter.all;
  final Set<int> _busyUserIds = {};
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

    final currentUserId = ref.watch(authProvider).user?.id;
    final users = ref.watch(adminUserListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Pengguna')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('admin-user-add'),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Tambah pengguna'),
      ),
      body: AppPage(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                key: const Key('admin-user-search'),
                controller: _searchController,
                onChanged: _searchDebouncer.schedule,
                decoration: InputDecoration(
                  labelText: 'Cari nama atau email',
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _roleChip('Semua peran', _UserRoleFilter.all),
                  _roleChip('Admin', _UserRoleFilter.admin),
                  _roleChip('Petugas', _UserRoleFilter.petugas),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _statusChip('Semua status', _UserStatusFilter.all),
                  _statusChip('Aktif', _UserStatusFilter.active),
                  _statusChip('Nonaktif', _UserStatusFilter.inactive),
                ],
              ),
            ),
            Expanded(
              child: users.when(
                loading: () => ListView.separated(
                  key: const Key('admin-user-loading'),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: 3,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, _) => const _UserSkeleton(),
                ),
                error: (error, _) => _errorList(error),
                data: (items) => _userList(items, currentUserId),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleChip(String label, _UserRoleFilter filter) => ChoiceChip(
    key: Key('admin-user-filter-role-${filter.name}'),
    label: Text(label),
    selected: _roleFilter == filter,
    onSelected: (_) => setState(() => _roleFilter = filter),
  );

  Widget _statusChip(String label, _UserStatusFilter filter) => ChoiceChip(
    key: Key('admin-user-filter-status-${filter.name}'),
    label: Text(label),
    selected: _statusFilter == filter,
    onSelected: (_) => setState(() => _statusFilter = filter),
  );

  Widget _errorList(Object error) {
    final detail = error is AppException
        ? error.message
        : 'Tidak dapat memuat daftar pengguna.';
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        key: const Key('admin-user-error'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 56),
          Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(detail, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              key: const Key('admin-user-retry'),
              onPressed: () => ref.invalidate(adminUserListProvider),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _userList(List<AdminUser> users, int? currentUserId) {
    final filtered = users.where((user) {
      final active = _optimisticActive[user.id] ?? user.isActive;
      final matchesQuery = _query.isEmpty ||
          user.name.toLowerCase().contains(_query) ||
          user.email.toLowerCase().contains(_query);
      final matchesRole = switch (_roleFilter) {
        _UserRoleFilter.all => true,
        _UserRoleFilter.admin => user.role == 'admin',
        _UserRoleFilter.petugas => user.role == 'petugas',
      };
      final matchesStatus = switch (_statusFilter) {
        _UserStatusFilter.all => true,
        _UserStatusFilter.active => active,
        _UserStatusFilter.inactive => !active,
      };
      return matchesQuery && matchesRole && matchesStatus;
    }).toList();

    return RefreshIndicator(
      onRefresh: _refresh,
      child: filtered.isEmpty
          ? ListView(
              key: const Key('admin-user-empty'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                EmptyState(
                  icon: Icons.people_outline,
                  title: users.isEmpty
                      ? 'Belum ada pengguna.'
                      : 'Tidak ada pengguna yang sesuai filter.',
                  description: users.isEmpty
                      ? 'Tambahkan akun admin atau petugas untuk mulai mengelola akses.'
                      : 'Ubah kata kunci atau filter untuk melihat pengguna lain.',
                ),
              ],
            )
          : ListView.separated(
              key: const Key('admin-user-list'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final user = filtered[index];
                final active = _optimisticActive[user.id] ?? user.isActive;
                final isSelf = user.id == currentUserId;
                final isBusy = _busyUserIds.contains(user.id);
                return _AdminUserCard(
                  user: user,
                  isActive: active,
                  isSelf: isSelf,
                  isBusy: isBusy,
                  onEdit: () => _openForm(user),
                  onDelete: () => _confirmDelete(user),
                  onActiveChanged: (active) => _setActive(user, active),
                );
              },
            ),
    );
  }

  Future<void> _refresh() async {
    try {
      final refreshedUsers = await ref.refresh(adminUserListProvider.future);
      if (refreshedUsers.isEmpty) return;
    } catch (_) {
      // AsyncValue menyimpan galat untuk ditampilkan oleh layar.
    }
  }

  Future<void> _openForm([AdminUser? user]) async {
    final saved = await showDialog<AdminUser>(
      context: context,
      builder: (_) => _AdminUserFormDialog(
        user: user,
        currentUserId: ref.read(authProvider).user?.id,
        onSave: ({
          required name,
          required email,
          required password,
          required role,
          required isActive,
        }) async {
          final repository = ref.read(adminUserRepositoryProvider);
          if (user == null) {
            return repository.createUser(
              name: name,
              email: email,
              password: password ?? '',
              role: role,
              isActive: isActive,
            );
          }
          return repository.updateUser(
            id: user.id,
            name: name,
            email: email,
            password: password,
            role: role,
            isActive: isActive,
          );
        },
      ),
    );
    if (!mounted || saved == null) return;
    ref.invalidate(adminUserListProvider);
    _showMessage(
      user == null
          ? 'Pengguna berhasil ditambahkan.'
          : 'Data pengguna berhasil diperbarui.',
    );
  }

  Future<void> _setActive(AdminUser user, bool isActive) async {
    if (user.id == ref.read(authProvider).user?.id) return;
    if (!isActive) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Nonaktifkan pengguna?'),
          content: Text('Nonaktifkan akun ${user.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: Key('admin-user-deactivate-confirm-${user.id}'),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Nonaktifkan'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      unawaited(AppHaptics.mediumImpact());
    } else {
      unawaited(AppHaptics.selectionClick());
    }
    if (!_busyUserIds.add(user.id)) return;
    setState(() => _optimisticActive[user.id] = isActive);
    try {
      await ref.read(adminUserRepositoryProvider).setActive(user, isActive);
      if (!mounted) return;
      _optimisticActive.remove(user.id);
      ref.invalidate(adminUserListProvider);
      _showMessage(isActive ? 'Pengguna diaktifkan.' : 'Pengguna dinonaktifkan.');
    } on AppException catch (error) {
      _optimisticActive.remove(user.id);
      _showMessage(_serverMessage(error));
    } catch (_) {
      _optimisticActive.remove(user.id);
      _showMessage('Tidak dapat memperbarui status pengguna.');
    } finally {
      _busyUserIds.remove(user.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _confirmDelete(AdminUser user) async {
    if (user.id == ref.read(authProvider).user?.id) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus pengguna?'),
        content: Text('Hapus akun ${user.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: Key('admin-user-delete-confirm-${user.id}'),
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !_busyUserIds.add(user.id)) return;
    unawaited(AppHaptics.mediumImpact());
    setState(() {});
    try {
      await ref.read(adminUserRepositoryProvider).deleteUser(user.id);
      if (!mounted) return;
      ref.invalidate(adminUserListProvider);
      _showMessage('Pengguna berhasil dihapus.');
    } on AppException catch (error) {
      _showMessage(_serverMessage(error));
    } catch (_) {
      _showMessage('Tidak dapat menghapus pengguna.');
    } finally {
      _busyUserIds.remove(user.id);
      if (mounted) setState(() {});
    }
  }

  String _serverMessage(AppException error) => error is ValidationException
      ? error.serverMessage ?? error.message
      : error.message;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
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

class _AdminUserCard extends StatelessWidget {
  const _AdminUserCard({
    required this.user,
    required this.isActive,
    required this.isSelf,
    required this.isBusy,
    required this.onEdit,
    required this.onDelete,
    required this.onActiveChanged,
  });

  final AdminUser user;
  final bool isActive;
  final bool isSelf;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onActiveChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Card(
      key: Key('admin-user-${user.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    user.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                RoleChip(label: user.roleLabel, role: user.role),
              ],
            ),
            const SizedBox(height: 8),
            Text(user.email, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (user.googleLinked) ...[
              const SizedBox(height: 8),
              Container(
                key: Key('admin-user-google-linked-${user.id}'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.primaryTint,
                  borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.link_outlined, size: 16, color: tokens.primary),
                    const SizedBox(width: 4),
                    Text(
                      'Google terhubung',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: tokens.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              _lastLoginText(user),
              key: Key('admin-user-last-login-${user.id}'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: tokens.muted,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _UserActiveChip(user: user, isActive: isActive),
                const Spacer(),
                IconButton(
                  key: Key('admin-user-edit-${user.id}'),
                  tooltip: 'Ubah ${user.name}',
                  onPressed: isBusy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
                IconButton(
                  key: Key('admin-user-delete-${user.id}'),
                  tooltip: isSelf
                      ? 'Akun Anda tidak dapat dihapus sendiri'
                      : 'Hapus ${user.name}',
                  onPressed: isSelf || isBusy ? null : onDelete,
                  icon: const Icon(Icons.delete_outline),
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(child: Text('Status akun: ${isActive ? 'Aktif' : 'Nonaktif'}')),
                Switch(
                  key: Key('admin-user-toggle-${user.id}'),
                  value: isActive,
                  onChanged: isSelf || isBusy ? null : onActiveChanged,
                ),
              ],
            ),
            if (isSelf)
              Text(
                'Akun Anda tidak dapat dihapus, dinonaktifkan, atau diturunkan perannya sendiri.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: tokens.muted,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _lastLoginText(AdminUser user) {
    final time = user.lastLoginAt;
    if (time == null) return 'Belum pernah masuk';
    final formatted = DateFormatter.formatDateTime(
      time.toUtc().toIso8601String(),
    ).replaceFirst(', ', ' ').replaceAll(':', '.');
    final method = switch (user.lastLoginMethod) {
      'google' => 'Google',
      'password' => 'Kata sandi',
      _ => null,
    };
    return 'Login terakhir: $formatted WIB${method == null ? '' : ' · $method'}';
  }
}

class _UserActiveChip extends StatelessWidget {
  const _UserActiveChip({required this.user, required this.isActive});

  final AdminUser user;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = isActive ? tokens.normalOn : tokens.offlineOn;
    final background = isActive
        ? tokens.normalContainer
        : tokens.offlineContainer;
    return Container(
      key: Key('admin-user-status-${user.id}'),
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? Icons.check_circle_outline : Icons.block_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            isActive ? 'Aktif' : 'Nonaktif',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _UserSkeleton extends StatelessWidget {
  const _UserSkeleton();

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBox(width: 160, height: 18),
              SkeletonBox(width: 76, height: 28, radius: 999),
            ],
          ),
          const SizedBox(height: 10),
          const SkeletonBox(width: 210, height: 14),
          const SizedBox(height: 14),
          const SkeletonBox(width: 100, height: 28, radius: 999),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) => SkeletonBox(
              width: constraints.maxWidth * 0.7,
              height: 42,
            ),
          ),
        ],
      ),
    ),
  );
}

class _AdminUserFormDialog extends StatefulWidget {
  const _AdminUserFormDialog({
    required this.user,
    required this.currentUserId,
    required this.onSave,
  });

  final AdminUser? user;
  final int? currentUserId;
  final _SaveAdminUser onSave;

  @override
  State<_AdminUserFormDialog> createState() => _AdminUserFormDialogState();
}

class _AdminUserFormDialogState extends State<_AdminUserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late String _role;
  bool _showPassword = false;
  bool _saving = false;
  String? _generalError;
  Map<String, List<String>> _serverErrors = {};

  bool get _isSelf => widget.user?.id == widget.currentUserId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user?.name ?? '');
    _emailController = TextEditingController(text: widget.user?.email ?? '');
    _passwordController = TextEditingController();
    _role = widget.user?.role ?? 'petugas';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.clear();
    _passwordController.dispose();
    super.dispose();
  }

  String _safeServerText(String text) {
    final password = _passwordController.text;
    return password.isEmpty ? text : text.replaceAll(password, '[disamarkan]');
  }

  String? _serverError(String field) {
    final errors = _serverErrors[field];
    return errors == null || errors.isEmpty ? null : _safeServerText(errors.first);
  }

  Map<String, List<String>> _sanitizedServerErrors(
    Map<String, List<String>>? errors,
  ) => {
    for (final entry in (errors ?? const <String, List<String>>{}).entries)
      entry.key: entry.value.map(_safeServerText).toList(),
  };

  String? _validateName(String? value) {
    return _serverError('name') ??
        (value == null || value.trim().isEmpty ? 'Nama wajib diisi.' : null);
  }

  String? _validateEmail(String? value) {
    final server = _serverError('email');
    if (server != null) return server;
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email wajib diisi.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Masukkan email yang valid.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final server = _serverError('password');
    if (server != null) return server;
    if (widget.user == null && (value == null || value.isEmpty)) {
      return 'Kata sandi wajib diisi.';
    }
    // OpenAPI UserWrite tidak menetapkan minLength untuk password.
    return null;
  }

  void _clearServerError(String field) {
    if (!_serverErrors.containsKey(field)) return;
    setState(() {
      _serverErrors = {..._serverErrors}..remove(field);
      _generalError = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _generalError = null;
      _serverErrors = {};
    });
    try {
      final saved = await widget.onSave(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text.isEmpty
            ? null
            : _passwordController.text,
        role: _role,
        isActive: widget.user?.isActive ?? true,
      );
      if (mounted) Navigator.pop(context, saved);
    } on ValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _serverErrors = _sanitizedServerErrors(error.errors);
        _generalError = _safeServerText(
          error.serverMessage ?? error.message,
        );
      });
      _formKey.currentState?.validate();
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _generalError = _safeServerText(error.message));
    } catch (_) {
      if (!mounted) return;
      setState(() => _generalError = 'Pengguna tidak dapat disimpan. Coba lagi.');
    } finally {
      if (mounted) {
        _passwordController.clear();
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.user == null ? 'Tambah pengguna' : 'Ubah pengguna'),
    content: SizedBox(
      width: 360,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('admin-user-name-field'),
                controller: _nameController,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Nama'),
                validator: _validateName,
                onChanged: (_) => _clearServerError('name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('admin-user-email-field'),
                controller: _emailController,
                enabled: !_saving,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Email'),
                // Penanda agar pengguna memakai alamat yang sama dengan akun Google.
                validator: _validateEmail,
                onChanged: (_) => _clearServerError('email'),
              ),
              const Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'Email ini juga dipakai untuk masuk dengan Google. Pastikan sama dengan akun Gmail pengguna.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('admin-user-password-field'),
                controller: _passwordController,
                enabled: !_saving,
                obscureText: !_showPassword,
                decoration: InputDecoration(
                  labelText: widget.user == null
                      ? 'Kata sandi'
                      : 'Kata sandi (opsional)',
                  errorText: _serverError('password'),
                  suffixIcon: IconButton(
                    key: const Key('admin-user-password-visibility'),
                    tooltip: _showPassword ? 'Sembunyikan kata sandi' : 'Lihat kata sandi',
                    onPressed: _saving
                        ? null
                        : () => setState(() => _showPassword = !_showPassword),
                    icon: Icon(
                      _showPassword ? Icons.visibility_off : Icons.visibility,
                    ),
                  ),
                ),
                validator: _validatePassword,
                onChanged: (_) => _clearServerError('password'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('admin-user-role-field'),
                initialValue: _role,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Peran',
                  helperText: _isSelf ? 'Peran akun Anda tetap Admin.' : null,
                  errorText: _serverError('role'),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'admin',
                    child: Text('Admin', overflow: TextOverflow.ellipsis),
                  ),
                  DropdownMenuItem(
                    value: 'petugas',
                    child: Text('Petugas', overflow: TextOverflow.ellipsis),
                  ),
                ],
                onChanged: _isSelf || _saving
                    ? null
                    : (role) {
                        if (role != null) {
                          setState(() {
                            _role = role;
                            _serverErrors = {..._serverErrors}..remove('role');
                            _generalError = null;
                          });
                        }
                      },
              ),
              if (_generalError != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _generalError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
        child: const Text('Batal'),
      ),
      LoadingButton(
        key: const Key('admin-user-save'),
        onPressed: _submit,
        loading: _saving,
        label: 'Simpan',
      ),
    ],
  );
}
