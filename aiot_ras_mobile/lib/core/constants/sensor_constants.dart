import 'package:flutter/material.dart';

/// Label, satuan, ikon, dan metadata parameter sensor.
/// Harus konsisten dengan backend `SensorParameter.php` (urutan dan satuan).
class SensorMeta {
  const SensorMeta({
    required this.key,
    required this.label,
    required this.shortLabel,
    required this.unit,
    required this.decimalPlaces,
    required this.icon,
  });

  final String key;

  /// Label resmi (dipakai kartu detail, pesan, dan nama lengkap).
  final String label;

  /// Label ringkas untuk ubin parameter (DESIGN.md 6.3).
  final String shortLabel;
  final String unit;
  final int decimalPlaces;
  final IconData icon;
}

class SensorConstants {
  SensorConstants._();

  /// Urutan tetap DESIGN.md 5.2: pH, Suhu, Amonia, Kekeruhan, DO, Level air.
  static const List<SensorMeta> parameters = [
    SensorMeta(
      key: 'ph',
      label: 'pH',
      shortLabel: 'pH',
      unit: 'pH',
      decimalPlaces: 2,
      icon: Icons.science_outlined,
    ),
    SensorMeta(
      key: 'temperature',
      label: 'Suhu',
      shortLabel: 'Suhu',
      unit: '°C',
      decimalPlaces: 2,
      icon: Icons.thermostat,
    ),
    SensorMeta(
      key: 'ammonia',
      label: 'Amonia',
      shortLabel: 'Amonia',
      unit: 'mg/L',
      decimalPlaces: 3,
      icon: Icons.air,
    ),
    SensorMeta(
      key: 'turbidity',
      label: 'Kekeruhan',
      shortLabel: 'Kekeruhan',
      unit: 'NTU',
      decimalPlaces: 2,
      icon: Icons.visibility_outlined,
    ),
    SensorMeta(
      key: 'dissolved_oxygen',
      label: 'Oksigen Terlarut (DO)',
      shortLabel: 'Oksigen (DO)',
      unit: 'mg/L',
      decimalPlaces: 2,
      icon: Icons.speed,
    ),
    SensorMeta(
      key: 'water_level',
      label: 'Level Air',
      shortLabel: 'Level Air',
      unit: '%',
      decimalPlaces: 2,
      icon: Icons.straighten,
    ),
  ];

  static SensorMeta? findByKey(String key) {
    for (final meta in parameters) {
      if (meta.key == key) return meta;
    }
    return null;
  }
}
