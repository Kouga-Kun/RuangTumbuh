param(
    [int]$Port = 8000,
    [switch]$Rebuild
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$frontendDir = Join-Path $projectRoot 'frontend'
$routerScript = Join-Path $PSScriptRoot 'share_router.php'
$indexFile = Join-Path $frontendDir 'build\web\index.html'

function Resolve-Cloudflared {
    $cmd = Get-Command cloudflared -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $candidates = @(
        'C:\Program Files (x86)\cloudflared\cloudflared.exe',
        'C:\Program Files\cloudflared\cloudflared.exe',
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\cloudflared.exe')
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { return $c }
    }
    return $null
}

$cf = Resolve-Cloudflared
if (-not $cf) {
    Write-Host "cloudflared belum ditemukan. Pasang dengan:" -ForegroundColor Yellow
    Write-Host "  winget install --id Cloudflare.cloudflared --accept-package-agreements --accept-source-agreements"
    exit 1
}

if ($Rebuild -or -not (Test-Path $indexFile)) {
    Write-Host "Membangun Flutter Web (mode 1-link: API_BASE_URL=/api/v1)..." -ForegroundColor Cyan
    Push-Location $frontendDir
    try {
        & flutter build web --release --dart-define=API_BASE_URL=/api/v1
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    } finally {
        Pop-Location
    }
}

$phpCmd = (Get-Command php -ErrorAction Stop).Source
Write-Host "Menjalankan server lokal RuangTumbuh di http://127.0.0.1:$Port ..." -ForegroundColor Green
$phpProc = Start-Process -FilePath $phpCmd `
    -ArgumentList @('-S', "127.0.0.1:$Port", $routerScript) `
    -WorkingDirectory $projectRoot `
    -PassThru -NoNewWindow

try {
    Write-Host "Membuka Cloudflare Quick Tunnel (tekan Ctrl+C untuk berhenti)..." -ForegroundColor Cyan
    Write-Host "Tunggu link https://....trycloudflare.com muncul di bawah ini:" -ForegroundColor Yellow
    & $cf tunnel --url "http://127.0.0.1:$Port" --no-autoupdate
} finally {
    if ($phpProc -and -not $phpProc.HasExited) {
        Write-Host "`nMenghentikan server lokal PHP..." -ForegroundColor DarkGray
        Stop-Process -Id $phpProc.Id -Force -ErrorAction SilentlyContinue
    }
}
