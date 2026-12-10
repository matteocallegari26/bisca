# Prova della versione portatile: sovrascrivere la cartella con una nuova e
# avviarla non deve toccare i salvataggi. Lavora in una cartella temporanea,
# con una %APPDATA% finta: i salvataggi veri non vengono mai aperti.
# Uso: powershell -ExecutionPolicy Bypass -File tests\prova-portatile.ps1
param([string]$Zip = (Get-ChildItem (Join-Path $PSScriptRoot '..\dist\Bisca-*-portatile.zip') | Sort-Object LastWriteTime | Select-Object -Last 1).FullName)
$ErrorActionPreference = 'Stop'

$base = Join-Path ([IO.Path]::GetTempPath()) ('bisca-prova-' + [Guid]::NewGuid().ToString('N'))
$oldAppData = $env:APPDATA
try {
  $env:APPDATA = Join-Path $base 'AppData'
  $saves = Join-Path $env:APPDATA 'Bisca'
  New-Item -ItemType Directory -Force $saves | Out-Null

  # "versione vecchia": la cartella del gioco con un file cambiato
  Expand-Archive -LiteralPath $Zip -DestinationPath $base
  $exe = Join-Path $base 'Bisca\Bisca.exe'
  $good = (Get-FileHash $exe).Hash
  [IO.File]::WriteAllText((Join-Path $base 'Bisca\license.txt'), 'vecchia')

  # salvataggi come li scrive il gioco
  $files = @{
    settings = 'return {speed=2,volume=0.3,crt="leggero",fullscreen=false,lang="it"}'
    record   = 'return {bestScore=48210,bestGiro=7,games=3,sorsi=23}'
    run      = 'return {run={version=1,seed=1234}}'
  }
  foreach ($k in $files.Keys) { [IO.File]::WriteAllText((Join-Path $saves $k), $files[$k]) }
  $before = @{}
  foreach ($k in $files.Keys) { $before[$k] = (Get-FileHash (Join-Path $saves $k)).Hash }

  # si estrae la nuova sopra la vecchia e si avvia
  Expand-Archive -LiteralPath $Zip -DestinationPath $base -Force
  if ((Get-Content (Join-Path $base 'Bisca\license.txt') -Raw) -eq 'vecchia') { throw 'i file del gioco non sono stati aggiornati' }
  if ((Get-FileHash $exe).Hash -ne $good) { throw "l'eseguibile non è quello nuovo" }
  $p = Start-Process -FilePath $exe -ArgumentList '--smoke' -Wait -PassThru
  if ($p.ExitCode -ne 0) { throw "il gioco aggiornato non parte (codice $($p.ExitCode))" }

  foreach ($k in $files.Keys) {
    $f = Join-Path $saves $k
    if (-not (Test-Path $f)) { throw "salvataggio sparito: $k" }
    if ((Get-FileHash $f).Hash -ne $before[$k]) { throw "salvataggio cambiato: $k" }
  }
  # e il gioco ha letto proprio quella cartella, non ne ha creata un'altra accanto all'exe
  $extra = @(Get-ChildItem (Join-Path $base 'Bisca') -Recurse -File | Where-Object { $_.Name -in 'settings', 'record', 'run' })
  if ($extra.Count -gt 0) { throw 'ci sono salvataggi dentro la cartella del gioco' }
  Write-Host 'OK: cartella portatile sovrascritta, salvataggi intatti' -ForegroundColor Green
} catch {
  Write-Host "ERRORE: $_" -ForegroundColor Red
  exit 1
} finally {
  $env:APPDATA = $oldAppData
  if (Test-Path $base) { Remove-Item $base -Recurse -Force }
}
