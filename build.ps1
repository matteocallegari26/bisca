# Build di Bisca: test, icona, bisca.love, eseguibile in dist\Bisca e smoke test.
# Uso:  powershell -ExecutionPolicy Bypass -File build.ps1 [-Installer] [-LoveDir <cartella>] [-SkipSmoke]
# Su GitHub Actions: -LoveDir con LÖVE scaricato e -SkipSmoke (lì non c'è uno schermo).
param([switch]$Installer, [string]$LoveDir = 'C:\Program Files\LOVE', [switch]$SkipSmoke)

$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$root = (Get-Location).Path

function Fail([string]$msg) {
  Write-Host "ERRORE: $msg" -ForegroundColor Red
  exit 1
}

# La versione sta in src\version.lua
$version = [regex]::Match([IO.File]::ReadAllText((Join-Path $root 'src\version.lua')), 'return "([\d.]+)"').Groups[1].Value
if (-not $version) { Fail 'versione non trovata in src\version.lua' }

# 1. LÖVE
$loveDir = $LoveDir
$love = Join-Path $loveDir 'love.exe'
$lovec = Join-Path $loveDir 'lovec.exe'
if (-not (Test-Path $love) -or -not (Test-Path $lovec)) {
  Fail "LÖVE 11.5 non trovato in $loveDir (si installa con: winget install Love2d.Love2d)"
}

# 2. Test
Write-Host '[1/7] Test...'
& $lovec . --test
if ($LASTEXITCODE -ne 0) { Fail 'i test non passano' }

# 3. Icona
Write-Host '[2/7] Icone...'
& $lovec . --make-icon assets\bisca.ico
if ($LASTEXITCODE -ne 0 -or -not (Test-Path assets\bisca.ico)) { Fail "l'icona non è stata creata" }
# icone delle app per Android e iPhone (le usano gli script in tools\)
New-Item -ItemType Directory -Force build\icons | Out-Null
& $lovec . --make-icons build\icons
if ($LASTEXITCODE -ne 0 -or -not (Test-Path build\icons\icon-1024.png)) { Fail "le icone dei telefoni non sono state create" }

# 4. bisca.love: main.lua, conf.lua, src\ e assets\ (nomi con "/")
Write-Host '[3/7] bisca.love...'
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
Write-Host '[4/7] Eseguibile...'
$dist = Join-Path $root 'dist\Bisca'
if (Test-Path $dist) { Remove-Item $dist -Recurse -Force }
New-Item -ItemType Directory -Force $dist | Out-Null
$exe = Join-Path $dist 'Bisca.exe'
# icona e nome vanno messi prima di accodare il gioco: dopo, riscrivere le risorse lo perderebbe
Copy-Item $love $exe
& (Join-Path $root 'tools\icona-exe.ps1') -Exe $exe -Ico assets\bisca.ico -Nome Bisca -Versione $version
$out = [IO.File]::Open($exe, 'Append')
try {
  $bytes = [IO.File]::ReadAllBytes($lovePath)
  $out.Write($bytes, 0, $bytes.Length)
} finally {
  $out.Dispose()
}
Copy-Item (Join-Path $loveDir '*.dll') $dist
Copy-Item (Join-Path $loveDir 'license.txt') $dist
Copy-Item assets\bisca.ico $dist
# server per giocare via internet (docs\server.md)
[IO.File]::WriteAllText((Join-Path $dist 'server.bat'), "@echo off`r`n`"%~dp0Bisca.exe`" --server %*`r`n")

# 6. Smoke test dell'eseguibile
Write-Host '[5/7] Smoke test...'
if ($SkipSmoke) {
  Write-Host '      saltato (-SkipSmoke)'
} else {
  $p = Start-Process -FilePath $exe -ArgumentList '--smoke' -Wait -PassThru
  if ($p.ExitCode -ne 0) { Fail "lo smoke test dell'eseguibile è fallito (codice $($p.ExitCode))" }
}

# 7. Versione portatile: lo zip della cartella. Contiene solo i file del gioco,
#    quindi estrarlo sopra quella vecchia la aggiorna. I salvataggi stanno in
#    %APPDATA%\Bisca e non c'entrano.
Write-Host '[6/7] Versione portatile...'
$portable = Join-Path $root "dist\Bisca-$version-portatile.zip"
if (Test-Path $portable) { Remove-Item $portable -Force }
$zip = [IO.Compression.ZipFile]::Open($portable, 'Create')
try {
  foreach ($f in Get-ChildItem $dist -Recurse -File) {
    $name = 'Bisca/' + $f.FullName.Substring($dist.Length + 1).Replace('\', '/')
    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, $name, 'Optimal') | Out-Null
  }
} finally {
  $zip.Dispose()
}

# 8. Installer (facoltativo)
if ($Installer) {
  Write-Host '[7/7] Installer...' 
  $candidates = @(
    'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
  )
  $iscc = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
  if (-not $iscc) { Fail 'Inno Setup 6 non trovato (si installa con: winget install JRSoftware.InnoSetup)' }
  & $iscc "/DMyVersion=$version.0" installer\bisca.iss
  if ($LASTEXITCODE -ne 0) { Fail "la compilazione dell'installer è fallita" }
  if (-not (Test-Path dist\BiscaSetup.exe)) { Fail 'dist\BiscaSetup.exe non è stato creato' }
  Write-Host "Fatto: $exe, $portable e dist\BiscaSetup.exe" -ForegroundColor Green
} else {
  Write-Host '[7/7] Installer saltato (usa -Installer)'
  Write-Host "Fatto: $exe" -ForegroundColor Green
}
