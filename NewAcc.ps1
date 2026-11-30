# --- AUTOMATIKUS JOGOSULTSÁGEMELÉS ---
# Ellenőrizzük, hogy rendszergazdai jogosultsággal fut-e a szkript; ha nem,
# emelt szintű PowerShell folyamatban indítjuk újra.
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

# --- KONFIGURÁCIÓ BETÖLTÉSE (JSON) ---
# A külső config.json fájl UTF-8 kódolással olvassa be az adatokat, így az ékezetes
# nevek (É, Á, Ü, Ö stb.) biztonságosan kezelhetők a szkript kódolási gondjai nélkül.
$AktualisMappa = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$ConfigUtvonal = Join-Path -Path $AktualisMappa -ChildPath "config.json"

if (-not (Test-Path -Path $ConfigUtvonal)) {
    Write-Host "HIBA: A konfiguracios fajl nem talalhato: $ConfigUtvonal" -ForegroundColor Red
    Pause
    exit 1
}

try {
    $Config = Get-Content -Path $ConfigUtvonal -Raw -Encoding UTF8 | ConvertFrom-Json
}
catch {
    Write-Host "HIBA: A config.json fajl nem ervenyes JSON formatumu!" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor DarkRed
    Pause
    exit 1
}

# Beállítások kiolvasása a JSON objektumból, biztonságos alapértékekkel
$UjFelhasznalonev = if ($Config.UjFelhasznalonev) { [string]$Config.UjFelhasznalonev } else { "User1" }
$TeljesNev = if ($Config.TeljesNev) { [string]$Config.TeljesNev } else { "User Anna" }
$Leiras = if ($Config.Leiras) { [string]$Config.Leiras } else { "Helyi rendszergazdai fiok" }
$Jelszo = if ($null -ne $Config.Jelszo) { [string]$Config.Jelszo } else { "asdfg12345" }
$MasodikSzkriptNev = if ($Config.MasodikSzkriptNev) { [string]$Config.MasodikSzkriptNev } else { "OldAcc_Delete.ps1" }
$JelszoKiirasa = if ($null -ne $Config.KijelentkezesnelJelszoKiirasa) { [bool]$Config.KijelentkezesnelJelszoKiirasa } else { $true }

# --- 1. ÚJ HELYI FIÓK LÉTREHOZÁSA ---
Write-Host "1. Uj helyi fiok letrehozasa: $UjFelhasznalonev..." -ForegroundColor Cyan

$LetezoFiok = Get-LocalUser -Name $UjFelhasznalonev -ErrorAction SilentlyContinue
if (-not $LetezoFiok) {
    $SecurePassword = ConvertTo-SecureString -String $Jelszo -AsPlainText -Force
    New-LocalUser -Name $UjFelhasznalonev -FullName $TeljesNev -Description $Leiras -Password $SecurePassword | Out-Null
    Write-Host "   Uj fiok letrehozva: $UjFelhasznalonev" -ForegroundColor Green
}
else {
    Write-Host "   A(z) '$UjFelhasznalonev' fiok mar letezik, tovabblepes a csoporttagsag beallitasara." -ForegroundColor Yellow
}

# Hozzáadás a helyi Rendszergazdák csoporthoz jól ismert, nyelvfüggetlen SID alapján
Add-LocalGroupMember -SID "S-1-5-32-544" -Member $UjFelhasznalonev -ErrorAction SilentlyContinue
Write-Host "   Rendszergazdai jogosultsag beallitva." -ForegroundColor Green

# --- 2. BEJELENTKEZŐ KÉPERNYŐ ÜZENET (IDEIGLENES JELSZÓ) ---
# A Windows rendszerházirend (LegalNotice) segítségével a bejelentkező képernyőn
# megjeleníthető az ideiglenes jelszó; az OldAcc_Delete.ps1 ezt később törli.
$RegPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System"
if ($JelszoKiirasa) {
    Write-Host "2. Ideiglenes jelszo emlekezteto beallitasa a bejelentkezo kepernyore..." -ForegroundColor Cyan
    Set-ItemProperty -Path $RegPath -Name "legalnoticecaption" -Value "Elso bejelentkezes ($UjFelhasznalonev)"
    Set-ItemProperty -Path $RegPath -Name "legalnoticetext" -Value "Ideiglenes jelszo a belepeshez: $Jelszo"
    Write-Host "   Bejelentkezo kepernyo uzenet beallitva." -ForegroundColor Green
}
else {
    Write-Host "2. Bejelentkezo kepernyo uzenet kihagyva (konfiguracio szerint)." -ForegroundColor Gray
}

# --- 3. MÁSODIK SZKRIPT ÉS KONFIGURÁCIÓ ÁTMÁSOLÁSA ---
Write-Host "3. Masodik szkript es konfiguracio elhelyezese az uj profil Asztalan..." -ForegroundColor Cyan
$ForrasSzkript = Join-Path -Path $AktualisMappa -ChildPath $MasodikSzkriptNev
$UjAsztal = "C:\Users\$UjFelhasznalonev\Desktop"

if (-not (Test-Path -Path $ForrasSzkript)) {
    Write-Host "   FIGYELEM: A(z) '$MasodikSzkriptNev' nem talalhato itt: $AktualisMappa" -ForegroundColor Red
    Pause
    exit 1
}

if (-not (Test-Path -Path $UjAsztal)) {
    New-Item -ItemType Directory -Path $UjAsztal -Force | Out-Null
}

Copy-Item -Path $ForrasSzkript -Destination $UjAsztal -Force
if (Test-Path -Path $ConfigUtvonal) {
    Copy-Item -Path $ConfigUtvonal -Destination $UjAsztal -Force
}
Write-Host "   Fajlok atmasolva ide: $UjAsztal" -ForegroundColor Green

exit 0
