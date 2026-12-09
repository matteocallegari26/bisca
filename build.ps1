# Build di Bisca: test, icona, bisca.love, eseguibile in dist\Bisca e smoke test.
# Uso:  powershell -ExecutionPolicy Bypass -File build.ps1 [-Installer]
param([switch]$Installer)

$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$root = (Get-Location).Path

function Fail([string]$msg) {
  Write-Host "ERRORE: $msg" -ForegroundColor Red
  exit 1
}

# 1. LÖVE
$loveDir = 'C:\Program Files\LOVE'
$love = Join-Path $loveDir 'love.exe'
$lovec = Join-Path $loveDir 'lovec.exe'
if (-not (Test-Path $love) -or -not (Test-Path $lovec)) {
  Fail "LÖVE 11.5 non trovato in $loveDir (si installa con: winget install Love2d.Love2d)"
}

# 2. Test
Write-Host '[1/6] Test...'
& $lovec . --test
if ($LASTEXITCODE -ne 0) { Fail 'i test non passano' }

# 3. Icona
Write-Host '[2/6] Icona...'
& $lovec . --make-icon assets\bisca.ico
if ($LASTEXITCODE -ne 0 -or -not (Test-Path assets\bisca.ico)) { Fail "l'icona non è stata creata" }

# 4. bisca.love: main.lua, conf.lua, src\ e assets\ (nomi con "/")
Write-Host '[3/6] bisca.love...'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
New-Item -ItemType Directory -Force build | Out-Null
$lovePath = Join-Path $root 'build\bisca.love'
if (Test-Path $lovePath) { Remove-Item $lovePath -Force }
$files = @(Get-Item main.lua, conf.lua)
$files += Get-ChildItem src -Recurse -File
$files += Get-ChildItem assets -Recurse -File | Where-Object { $_.Extension -ne '.ico' }
$zip = [IO.Compression.ZipFile]::Open($lovePath, 'Create')
try {
  foreach ($f in $files) {
    $name = $f.FullName.Substring($root.Length + 1).Replace('\', '/')
    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, $name, 'Optimal') | Out-Null
  }
} finally {
  $zip.Dispose()
}
$check = [IO.Compression.ZipFile]::OpenRead($lovePath)
try {
  $bad = @($check.Entries | Where-Object { $_.FullName -match '\\' })
  $count = $check.Entries.Count
} finally {
  $check.Dispose()
}
if ($bad.Count -gt 0) { Fail 'nel bisca.love ci sono nomi con "\"' }
Write-Host "      $count file"

# 5. Eseguibile: love.exe + bisca.love, con le DLL di LÖVE e l'icona
Write-Host '[4/6] Eseguibile...'
$dist = Join-Path $root 'dist\Bisca'
if (Test-Path $dist) { Remove-Item $dist -Recurse -Force }
New-Item -ItemType Directory -Force $dist | Out-Null
$exe = Join-Path $dist 'Bisca.exe'
$out = [IO.File]::Create($exe)
try {
  foreach ($part in @($love, $lovePath)) {
    $bytes = [IO.File]::ReadAllBytes($part)
    $out.Write($bytes, 0, $bytes.Length)
  }
} finally {
  $out.Dispose()
}
Copy-Item (Join-Path $loveDir '*.dll') $dist
Copy-Item (Join-Path $loveDir 'license.txt') $dist
Copy-Item assets\bisca.ico $dist

# 6. Smoke test dell'eseguibile
Write-Host '[5/6] Smoke test...'
$p = Start-Process -FilePath $exe -ArgumentList '--smoke' -Wait -PassThru
if ($p.ExitCode -ne 0) { Fail "lo smoke test dell'eseguibile è fallito (codice $($p.ExitCode))" }

# 7. Installer (facoltativo)
if ($Installer) {
  Write-Host '[6/6] Installer...'
  $candidates = @(
    'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
  )
  $iscc = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
  if (-not $iscc) { Fail 'Inno Setup 6 non trovato (si installa con: winget install JRSoftware.InnoSetup)' }
  & $iscc installer\bisca.iss
  if ($LASTEXITCODE -ne 0) { Fail "la compilazione dell'installer è fallita" }
  if (-not (Test-Path dist\BiscaSetup.exe)) { Fail 'dist\BiscaSetup.exe non è stato creato' }
  Write-Host "Fatto: $exe e dist\BiscaSetup.exe" -ForegroundColor Green
} else {
  Write-Host '[6/6] Installer saltato (usa -Installer)'
  Write-Host "Fatto: $exe" -ForegroundColor Green
}
