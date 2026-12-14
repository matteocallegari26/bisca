# Chiave per firmare l'APK di Bisca: la crea (se non c'è) e la mette nei
# segreti del repository GitHub, ANDROID_KEYSTORE_B64 e ANDROID_KEYSTORE_PASS,
# che usa .github/workflows/release.yml.
# La password la scrivi tu: non viene salvata da nessuna parte sul PC.
# Uso: powershell -ExecutionPolicy Bypass -File tools\android\chiave.ps1
$ErrorActionPreference = 'Continue'
$repo = 'matteocallegari26/bisca'
$jks = Join-Path $env:USERPROFILE 'bisca-android.jks'
$keytool = 'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe'
$gh = 'C:\Program Files\GitHub CLI\gh.exe'
foreach ($f in @($keytool, $gh)) {
  if (-not (Test-Path $f)) { Write-Host "Manca $f" -ForegroundColor Red; exit 1 }
}

function Read-Password([string]$prompt) {
  $s = Read-Host $prompt -AsSecureString
  $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
  try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
}

if (Test-Path $jks) {
  Write-Host "La chiave c'è già: $jks"
  $pw = Read-Password 'Password della chiave'
} else {
  while ($true) {
    $pw = Read-Password 'Scegli una password per la chiave (almeno 6 caratteri)'
    $again = Read-Password 'Riscrivila uguale'
    if ($pw -ne $again) { Write-Host 'Le due password sono diverse, riprova.' -ForegroundColor Yellow; continue }
    if ($pw.Length -lt 6) { Write-Host 'Troppo corta, riprova.' -ForegroundColor Yellow; continue }
    break
  }
  & $keytool -genkeypair -keystore $jks -storetype PKCS12 -alias bisca -keyalg RSA -keysize 4096 `
    -validity 36500 -dname 'CN=Bisca' -storepass $pw -keypass $pw -noprompt *> $null
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path $jks)) { Write-Host 'keytool non è riuscito a creare la chiave.' -ForegroundColor Red; exit 1 }
  Write-Host "Chiave creata: $jks" -ForegroundColor Green
}

# la password deve aprire la chiave
& $keytool -list -keystore $jks -storepass $pw -alias bisca *> $null
if ($LASTEXITCODE -ne 0) { Write-Host 'Password sbagliata per questa chiave: rilancia lo script.' -ForegroundColor Red; exit 1 }

$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($jks))
& $gh secret set ANDROID_KEYSTORE_B64 -R $repo --body $b64
if ($LASTEXITCODE -ne 0) { Write-Host 'GitHub non ha preso la chiave.' -ForegroundColor Red; exit 1 }
& $gh secret set ANDROID_KEYSTORE_PASS -R $repo --body $pw
if ($LASTEXITCODE -ne 0) { Write-Host 'GitHub non ha preso la password.' -ForegroundColor Red; exit 1 }
& $gh secret list -R $repo
Write-Host ''
Write-Host "Fatto. Fai una copia di $jks (per esempio su una chiavetta) e tieni la password al sicuro:" -ForegroundColor Green
Write-Host "senza, gli aggiornamenti dell'APK non si installano sopra quelli vecchi." -ForegroundColor Green
