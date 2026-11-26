<?php

namespace App\Http\Middleware;

use App\Models\Device;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AuthenticateDevice
{
    /**
     * Memvalidasi otentisitas perangkat IoT melalui header X-Device-Key.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $deviceKey = $request->header('X-Device-Key');

        if (! is_string($deviceKey) || trim($deviceKey) === '') {
            return response()->json([
                'message' => 'Kunci perangkat wajib disertakan.',
                'code' => 'unauthenticated',
            ], 401);
        }

        $hash = hash('sha256', $deviceKey);
        $device = Device::where('api_key_hash', $hash)->first();

        if (! $device) {
            return response()->json([
                'message' => 'Kunci perangkat tidak valid.',
                'code' => 'unauthenticated',
            ], 401);
        }

        if (! $device->is_active) {
            return response()->json([
                'message' => 'Perangkat dinonaktifkan.',
                'code' => 'forbidden',
            ], 403);
        }

        // Sematkan instance perangkat pada request
        $request->attributes->set('device', $device);

        return $next($request);
    }
}
