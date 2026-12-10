# Prova del multigiocatore con più copie vere del gioco, che giocano da sole.
# Uso: powershell -ExecutionPolicy Bypass -File tests\prova-rete.ps1 [-Giocatori 3] [-Internet] [-Exe percorso]
#   -Internet  passa da un server separato invece che dalla rete locale
#   -Exe       prova l'eseguibile già costruito (dist\Bisca\Bisca.exe)
param([int]$Giocatori = 3, [switch]$Internet, [string]$Exe)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

$logs = Join-Path ([IO.Path]::GetTempPath()) ('bisca-rete-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $logs | Out-Null

function Start-Copy([string]$name, [string[]]$arguments) {
  $file = $Exe
  if (-not $file) { $file = 'C:\Program Files\LOVE\lovec.exe'; $arguments = @('.') + $arguments }
  $p = Start-Process -FilePath $file -ArgumentList $arguments -WorkingDirectory $root -PassThru `
    -RedirectStandardOutput (Join-Path $logs "$name.txt") -RedirectStandardError (Join-Path $logs "$name.err.txt")
  $null = $p.Handle   # serve per leggere poi il codice di uscita
  return $p
}

$server = $null
$address = @()
try {
  if ($Internet) {
    $server = Start-Copy 'server' @('--server', '47755')
    Start-Sleep -Seconds 2
    if ($server.HasExited) { throw 'il server non parte' }
    $address = @('--address', '127.0.0.1:47755')
  }
  $copies = @(Start-Copy 'oste' (@('--netplay', "host:$Giocatori") + $address))
  for ($i = 2; $i -le $Giocatori; $i++) { $copies += Start-Copy "ospite$i" (@('--netplay', 'join') + $address) }
  foreach ($p in $copies) { $p.WaitForExit() }
  Get-Content (Join-Path $logs 'oste.txt')
  if ($server) { Get-Content (Join-Path $logs 'server.txt') -Tail 2 }
  $bad = @($copies | Where-Object { $_.ExitCode -ne 0 })
  if ($bad.Count -gt 0) {
    Get-ChildItem $logs -Filter 'ospite*.txt' | ForEach-Object { Get-Content $_.FullName -Tail 3 }
    throw "$($bad.Count) copie su $Giocatori non sono arrivate in fondo"
  }
  Write-Host "OK: $Giocatori copie hanno giocato una partita intera" -ForegroundColor Green
} finally {
  if ($server -and -not $server.HasExited) { Stop-Process -Id $server.Id -Force }
  Remove-Item $logs -Recurse -Force -ErrorAction SilentlyContinue
}
