import '../../../core/network/api_client.dart';
import 'admin_device_model.dart';

abstract class AdminDeviceRepository {
  Future<List<AdminDevice>> listDevices();

  Future<CreatedAdminDevice> createDevice({
    required int pondId,
    required String name,
    required bool isActive,
  });

  Future<AdminDevice> updateDevice({
    required int id,
    required int pondId,
    required String name,
    required bool isActive,
  });

  Future<AdminDevice> setActive(AdminDevice device, bool isActive);

  Future<void> deleteDevice(int id);

  Future<String> rotateKey(int id);
}

class AdminDeviceRepositoryImpl implements AdminDeviceRepository {
  const AdminDeviceRepositoryImpl(this._client);

  final ApiClient _client;

  @override
  Future<List<AdminDevice>> listDevices() async {
    final devices = <AdminDevice>[];
    var page = 1;
    var lastPage = 1;

    while (page <= lastPage) {
      final response = await _client.get(
        'admin/devices',
        queryParameters: {'page': page, 'per_page': 100},
        requiresAuth: true,
      ) as Map<String, dynamic>;
      final data = response['data'] as List<dynamic>? ?? const [];
      devices.addAll(
        data.map(
          (item) => AdminDevice.fromJson(item as Map<String, dynamic>),
        ),
      );

      final meta = response['meta'];
      if (meta is Map && meta['last_page'] is num) {
        lastPage = (meta['last_page'] as num).toInt();
      } else {
        lastPage = page;
      }
      page++;
    }

    return devices;
  }

  @override
  Future<CreatedAdminDevice> createDevice({
    required int pondId,
    required String name,
    required bool isActive,
  }) async {
    final response = await _client.post(
      'admin/devices',
      body: _writePayload(pondId: pondId, name: name, isActive: isActive),
      requiresAuth: true,
    ) as Map<String, dynamic>;
    final data = response['data'] as Map<String, dynamic>;

    return CreatedAdminDevice(
      device: AdminDevice.fromJson(data),
      plainApiKey: data['plain_api_key'] as String?,
    );
  }

  @override
  Future<AdminDevice> updateDevice({
    required int id,
    required int pondId,
    required String name,
    required bool isActive,
  }) async {
    final response = await _client.patch(
      'admin/devices/$id',
      body: _writePayload(pondId: pondId, name: name, isActive: isActive),
      requiresAuth: true,
    ) as Map<String, dynamic>;
    return AdminDevice.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<AdminDevice> setActive(AdminDevice device, bool isActive) =>
      updateDevice(
        id: device.id,
        pondId: device.pondId,
        name: device.name,
        isActive: isActive,
      );

  @override
  Future<void> deleteDevice(int id) async {
    await _client.delete('admin/devices/$id', requiresAuth: true);
  }

  @override
  Future<String> rotateKey(int id) async {
    final response = await _client.post(
      'admin/devices/$id/rotate-key',
      body: const {},
      requiresAuth: true,
    ) as Map<String, dynamic>;
    return response['plain_api_key'] as String;
  }

  Map<String, dynamic> _writePayload({
    required int pondId,
    required String name,
    required bool isActive,
  }) => {
    'pond_id': pondId,
    'name': name.trim(),
    'is_active': isActive,
  };
}
