<?php

/**
 * Single-origin PHP CLI router for sharing RuangTumbuh via 1 URL (e.g. Cloudflare Tunnel).
 *
 * Usage:
 *   php -S 127.0.0.1:8000 scripts/share_router.php
 *
 * Routing:
 *   - /api/*, /sanctum/*, /up   -> Laravel REST API (backend/public/index.php)
 *   - /storage/*                -> Public uploaded files in backend/public/storage/
 *   - Existing static files     -> frontend/build/web/<path> (with proper MIME & caching)
 *   - All other GET/HEAD paths  -> frontend/build/web/index.html (Flutter SPA fallback)
 */

declare(strict_types=1);

$projectRoot = dirname(__DIR__);
$webRoot = realpath($projectRoot . '/frontend/build/web');
$backendPublic = realpath($projectRoot . '/backend/public');

$rawUri = $_SERVER['REQUEST_URI'] ?? '/';
$path = parse_url($rawUri, PHP_URL_PATH);
$path = is_string($path) ? rawurldecode($path) : '/';
if ($path === '') {
    $path = '/';
}

// 1. Forward backend API, Sanctum, and health routes directly to Laravel.
if (
    $path === '/up'
    || $path === '/api'
    || str_starts_with($path, '/api/')
    || str_starts_with($path, '/sanctum/')
) {
    if ($backendPublic === false) {
        http_response_code(500);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode(['success' => false, 'message' => 'Direktori backend/public tidak ditemukan.']);
        exit;
    }
    chdir($backendPublic);
    $_SERVER['DOCUMENT_ROOT'] = $backendPublic;
    $_SERVER['SCRIPT_FILENAME'] = $backendPublic . DIRECTORY_SEPARATOR . 'index.php';
    $_SERVER['SCRIPT_NAME'] = '/index.php';
    $_SERVER['PHP_SELF'] = '/index.php';
    require $backendPublic . DIRECTORY_SEPARATOR . 'index.php';
    return true;
}

// Helper to stream a static file with strict path-traversal protection and accurate MIME types.
$serveStatic = static function (string $filePath, string $allowedRoot, bool $noCache = false): bool {
    $real = realpath($filePath);
    if ($real === false || ! is_file($real)) {
        return false;
    }
    $prefix = rtrim($allowedRoot, DIRECTORY_SEPARATOR) . DIRECTORY_SEPARATOR;
    if (! str_starts_with($real, $prefix)) {
        return false;
    }

    $ext = strtolower(pathinfo($real, PATHINFO_EXTENSION));
    $mimeMap = [
        'html' => 'text/html; charset=utf-8',
        'js' => 'application/javascript; charset=utf-8',
        'mjs' => 'application/javascript; charset=utf-8',
        'css' => 'text/css; charset=utf-8',
        'json' => 'application/json; charset=utf-8',
        'wasm' => 'application/wasm',
        'png' => 'image/png',
        'jpg' => 'image/jpeg',
        'jpeg' => 'image/jpeg',
        'webp' => 'image/webp',
        'gif' => 'image/gif',
        'svg' => 'image/svg+xml',
        'ico' => 'image/x-icon',
        'ttf' => 'font/ttf',
        'otf' => 'font/otf',
        'woff' => 'font/woff',
        'woff2' => 'font/woff2',
        'txt' => 'text/plain; charset=utf-8',
        'map' => 'application/json; charset=utf-8',
        'bin' => 'application/octet-stream',
        'frag' => 'text/plain; charset=utf-8',
    ];

    $mime = $mimeMap[$ext] ?? (function_exists('mime_content_type') ? (mime_content_type($real) ?: 'application/octet-stream') : 'application/octet-stream');
    header('Content-Type: ' . $mime);
    header('Content-Length: ' . (string) filesize($real));
    header('X-Content-Type-Options: nosniff');

    if ($noCache || $ext === 'html' || basename($real) === 'flutter_service_worker.js' || basename($real) === 'version.json') {
        header('Cache-Control: no-cache, no-store, must-revalidate');
    } else {
        header('Cache-Control: public, max-age=3600');
    }

    if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'HEAD') {
        readfile($real);
    }
    return true;
};

// 2. Serve Laravel public storage files if requested.
if (str_starts_with($path, '/storage/') && $backendPublic !== false) {
    $storageRoot = realpath($backendPublic . '/storage');
    if ($storageRoot !== false) {
        $relStorage = substr($path, strlen('/storage/'));
        if ($serveStatic($storageRoot . DIRECTORY_SEPARATOR . $relStorage, $storageRoot)) {
            return true;
        }
    }
    http_response_code(404);
    echo 'File tidak ditemukan.';
    return true;
}

// 3. Ensure Flutter Web release build exists.
if ($webRoot === false || ! is_file($webRoot . DIRECTORY_SEPARATOR . 'index.html')) {
    http_response_code(503);
    header('Content-Type: text/plain; charset=utf-8');
    echo "Frontend belum di-build. Jalankan:\n  cd frontend && flutter build web --release --dart-define=API_BASE_URL=/api/v1\n";
    return true;
}

// 4. Serve exact static files from frontend/build/web/.
if ($path !== '/') {
    $relative = ltrim($path, '/');
    if ($serveStatic($webRoot . DIRECTORY_SEPARATOR . $relative, $webRoot)) {
        return true;
    }

    // Do not fall back to index.html for missing static assets with extensions.
    $ext = strtolower(pathinfo($relative, PATHINFO_EXTENSION));
    if (in_array($ext, ['js', 'mjs', 'css', 'wasm', 'png', 'jpg', 'jpeg', 'webp', 'svg', 'ico', 'ttf', 'otf', 'woff', 'woff2', 'json', 'map'], true)) {
        http_response_code(404);
        header('Content-Type: text/plain; charset=utf-8');
        echo 'Asset tidak ditemukan: ' . $path;
        return true;
    }
}

// 5. Fallback all SPA routes to Flutter Web index.html.
$serveStatic($webRoot . DIRECTORY_SEPARATOR . 'index.html', $webRoot, true);
return true;
