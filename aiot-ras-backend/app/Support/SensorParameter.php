<?php

namespace App\Support;

class SensorParameter
{
    public const PH = 'ph';

    public const TEMPERATURE = 'temperature';

    public const AMMONIA = 'ammonia';

    public const TURBIDITY = 'turbidity';

    public const WATER_LEVEL = 'water_level';

    public const DISSOLVED_OXYGEN = 'dissolved_oxygen';

    /**
     * Daftar seluruh parameter sensor dengan urutan tetap sesuai DESIGN.md 5.2:
     * pH, Suhu, Amonia, Kekeruhan, Oksigen terlarut (DO), Level air.
     *
     * @return array<string>
     */
    public static function all(): array
    {
        return [
            self::PH,
            self::TEMPERATURE,
            self::AMMONIA,
            self::TURBIDITY,
            self::DISSOLVED_OXYGEN,
            self::WATER_LEVEL,
        ];
    }

    /**
     * Nama ikon Lucide pada komponen <x-icon> untuk parameter.
     */
    public static function icon(string $parameter): string
    {
        return match ($parameter) {
            self::PH => 'droplet',
            self::TEMPERATURE => 'thermometer',
            self::AMMONIA => 'wind',
            self::TURBIDITY => 'eye',
            self::WATER_LEVEL => 'ruler',
            self::DISSOLVED_OXYGEN => 'gauge',
            default => 'activity',
        };
    }

    /**
     * Label resmi berbahasa Indonesia untuk parameter sensor.
     */
    public static function label(string $parameter): string
    {
        return match ($parameter) {
            self::PH => 'pH',
            self::TEMPERATURE => 'Suhu',
            self::AMMONIA => 'Amonia',
            self::TURBIDITY => 'Kekeruhan',
            self::WATER_LEVEL => 'Level Air',
            self::DISSOLVED_OXYGEN => 'Oksigen Terlarut (DO)',
            default => ucfirst(str_replace('_', ' ', $parameter)),
        };
    }

    /**
     * Label ringkas untuk ubin parameter (DESIGN.md 6.3) agar tidak pecah kata
     * pada kartu sempit. Nama lengkap tetap dipakai kartu parameter dan pesan.
     */
    public static function shortLabel(string $parameter): string
    {
        return match ($parameter) {
            self::DISSOLVED_OXYGEN => 'Oksigen (DO)',
            default => self::label($parameter),
        };
    }

    /**
     * Satuan pengukuran untuk parameter.
     */
    public static function unit(string $parameter): string
    {
        return match ($parameter) {
            self::PH => 'pH',
            self::TEMPERATURE => '°C',
            self::AMMONIA => 'mg/L',
            self::TURBIDITY => 'NTU',
            self::WATER_LEVEL => '%',
            self::DISSOLVED_OXYGEN => 'mg/L',
            default => '',
        };
    }

    /**
     * Format nilai angka untuk tampilan manusia.
     */
    public static function formatValue(string $parameter, float|int $value): string
    {
        return match ($parameter) {
            self::AMMONIA => number_format((float) $value, 3, '.', ''),
            self::PH, self::TEMPERATURE, self::TURBIDITY, self::WATER_LEVEL, self::DISSOLVED_OXYGEN => number_format((float) $value, 2, '.', ''),
            default => (string) $value,
        };
    }

    /**
     * Angka tampilan dengan desimal koma dan ribuan titik (locale id_ID),
     * tanpa nol desimal yang tidak perlu. Contoh: 7,20 -> 7,2; 8,00 -> 8.
     */
    public static function formatNumber(float|int $value, int $maxDecimals = 2): string
    {
        $formatted = number_format((float) $value, $maxDecimals, ',', '.');

        if (str_contains($formatted, ',')) {
            $formatted = rtrim(rtrim($formatted, '0'), ',');
        }

        return $formatted;
    }

    /**
     * Jumlah angka desimal tampilan per parameter (aturan tunggal backend).
     * Amonia 3 desimal, parameter lain 2 desimal.
     */
    public static function decimals(string $parameter): int
    {
        return $parameter === self::AMMONIA ? 3 : 2;
    }

    /**
     * Nilai parameter siap tampil: amonia 3 desimal, parameter lain 2 desimal.
     */
    public static function formatDisplay(string $parameter, float|int $value): string
    {
        return self::formatNumber($value, self::decimals($parameter));
    }
}
