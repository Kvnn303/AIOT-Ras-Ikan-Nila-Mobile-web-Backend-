<?php

namespace App\Support;

use Carbon\CarbonInterface;
use Illuminate\Support\Carbon;

/**
 * Format waktu tampilan sesuai DESIGN.md bagian 5.3:
 * - WIB (Asia/Jakarta), format 24 jam.
 * - Waktu relatif berbahasa Indonesia.
 * Data tetap disimpan dalam UTC; konversi hanya saat tampil.
 */
class TimeDisplay
{
    public const TIMEZONE = 'Asia/Jakarta';

    public static function wib(CarbonInterface|string|null $at, string $format = 'H:i'): ?string
    {
        if ($at === null) {
            return null;
        }

        return Carbon::parse($at)->setTimezone(self::TIMEZONE)->format($format);
    }

    public static function wibDateTime(CarbonInterface|string|null $at): ?string
    {
        return self::wib($at, 'd/m/Y H:i');
    }

    public static function wibLongDate(CarbonInterface|string|null $at): ?string
    {
        return self::wib($at, 'l, j F Y');
    }

    /**
     * Waktu relatif bahasa Indonesia: "baru saja", "11 menit lalu", dst.
     */
    public static function relative(CarbonInterface|string|null $at): ?string
    {
        if ($at === null) {
            return null;
        }

        $seconds = now()->getTimestamp() - Carbon::parse($at)->getTimestamp();

        if ($seconds < 60) {
            return 'baru saja';
        }

        $minutes = intdiv($seconds, 60);
        if ($minutes < 60) {
            return "{$minutes} menit lalu";
        }

        $hours = intdiv($seconds, 3600);
        if ($hours < 24) {
            return "{$hours} jam lalu";
        }

        if ($hours < 48) {
            return 'kemarin';
        }

        $days = intdiv($seconds, 86400);

        return "{$days} hari lalu";
    }

    /**
     * Baris pembaruan kartu: "Diperbarui 08:33 WIB · 11 menit lalu".
     */
    public static function updated(CarbonInterface|string|null $at): ?string
    {
        if ($at === null) {
            return null;
        }

        return 'Diperbarui '.self::wib($at).' WIB · '.self::relative($at);
    }

    /**
     * Baris data lama saat perangkat offline: "Data terakhir 08:33 WIB".
     */
    public static function lastData(CarbonInterface|string|null $at): ?string
    {
        if ($at === null) {
            return null;
        }

        return 'Data terakhir '.self::wib($at).' WIB';
    }
}
