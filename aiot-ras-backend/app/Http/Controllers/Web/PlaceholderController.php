<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\View\View;

class PlaceholderController extends Controller
{
    public function __invoke(Request $request): View
    {
        $titles = [
            'admin/devices' => 'Perangkat',
            'admin/thresholds' => 'Ambang Batas',
            'admin/users' => 'Pengguna',
        ];

        $path = ltrim($request->path(), '/');
        $title = $titles[$path] ?? 'Halaman Admin';

        return view('web.admin.placeholder', compact('title'));
    }
}
