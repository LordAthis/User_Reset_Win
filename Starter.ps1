# --- AUTOMATIKUS JOGOSULTSÁGEMELÉS ---
# Ellenőrizzük, hogy rendszergazdai jogosultsággal fut-e a szkript; ha nem,
# emelt szintű PowerShell folyamatban indítjuk újra.
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

# --- ÖNÁLLÓ MOTW (ZONE.IDENTIFIER) FELOLDÁS ---
# Feloldjuk a letöltési zárolást a jelenlegi mappában található scripteken és JSON fájlokon,
# hogy az egymást hívó fájlok ne akadjanak el a Mark of the Web tiltásán.
$AktualisMappa = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
Get-ChildItem -Path $AktualisMappa -File -Include "*.ps1", "*.json" -ErrorAction SilentlyContinue | ForEach-Object {
    if (Get-Item -Path $_.FullName -Stream "Zone.Identifier" -ErrorAction SilentlyContinue) {
        Unblock-File -Path $_.FullName -ErrorAction SilentlyContinue
    }
}

# --- KONFIGURÁCIÓ BETÖLTÉSE ---
$ConfigUtvonal = Join-Path -Path $AktualisMappa -ChildPath "config.json"
$AlapertelmezettUjFiok = "User1"
$AlapertelmezettJelszo = "asdfg12345"

if (Test-Path -Path $ConfigUtvonal) {
    try {
        $Config = Get-Content -Path $ConfigUtvonal -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($Config.UjFelhasznalonev) { $AlapertelmezettUjFiok = [string]$Config.UjFelhasznalonev }
        if ($null -ne $Config.Jelszo) { $AlapertelmezettJelszo = [string]$Config.Jelszo }
    }
    catch {
        Write-Host "FIGYELEM: A config.json nem olvashato, alapertelmezett ertekek lesznek hasznalva." -ForegroundColor Yellow
    }
}

$NewAccSzkript = Join-Path -Path $AktualisMappa -ChildPath "NewAcc.ps1"
$OldAccDeleteSzkript = Join-Path -Path $AktualisMappa -ChildPath "OldAcc_Delete.ps1"

Write-Host "========================================================" -ForegroundColor Cyan
Write-Host "   USER RESET WIN - INDITO (STARTER)" -ForegroundColor Cyan
Write-Host "========================================================`n" -ForegroundColor Cyan

# --- 1. LÉPÉS: ÚJ FIÓK LÉTREHOZÁSA (NEWACC.PS1) ---
if (-not (Test-Path -Path $NewAccSzkript)) {
    Write-Host "HIBA: A NewAcc.ps1 nem talalhato: $NewAccSzkript" -ForegroundColor Red
    Pause
    exit
}

Write-Host "1. lepes: NewAcc.ps1 futtatasa..." -ForegroundColor Cyan
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "`"$NewAccSzkript`""
if ($LASTEXITCODE -ne 0) {
    Write-Host "HIBA: A NewAcc.ps1 hibaval zárult (kod: $LASTEXITCODE). A folyamat leall." -ForegroundColor Red
    Pause
    exit
}

# --- 2. LÉPÉS: OLDACC_DELETE.PS1 ÉS STARTER.PS1 ÁTMÁSOLÁSA AZ ÚJ PROFIL ASZTALÁRA ---
$UjAsztal = "C:\Users\$AlapertelmezettUjFiok\Desktop"
if (-not (Test-Path -Path $UjAsztal)) {
    New-Item -ItemType Directory -Path $UjAsztal -Force | Out-Null
}

if (Test-Path -Path $OldAccDeleteSzkript) {
    Copy-Item -Path $OldAccDeleteSzkript -Destination $UjAsztal -Force
    Write-Host "OldAcc_Delete.ps1 atmasolva ide: $UjAsztal" -ForegroundColor Green
}
else {
    Write-Host "FIGYELEM: Az OldAcc_Delete.ps1 nem talalhato: $OldAccDeleteSzkript" -ForegroundColor Yellow
}

if (Test-Path -Path $ConfigUtvonal) {
    Copy-Item -Path $ConfigUtvonal -Destination $UjAsztal -Force
}

# Rákérdezünk, hogy a Starter.ps1 is másolja-e át magát az új profil Asztalára,
# és automatikusan elinduljon-e az új fiókba történő első belépéskor.
$AutoInditasValasz = Read-Host "`nAtmasoljam a Starter.ps1 fajlt az uj profil Asztalara, es automatikusan elinduljon az uj fiokba belepeskor? (i/n)"

if ($AutoInditasValasz -eq "i" -or $AutoInditasValasz -eq "I") {
    $CelStarter = Join-Path -Path $UjAsztal -ChildPath "Starter.ps1"
    Copy-Item -Path $PSCommandPath -Destination $CelStarter -Force
    if (Test-Path -Path $CelStarter -Stream "Zone.Identifier" -ErrorAction SilentlyContinue) {
        Unblock-File -Path $CelStarter -ErrorAction SilentlyContinue
    }

    # Egyszeri automatikus indítás (RunOnce) beállítása a helyi gép szintjén;
    # a névben szereplő csillag (*) gondoskodik róla, hogy a Windows a futás után eltávolítsa.
    $RunOnceKulcs = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce"
    $ParancsSor = "powershell.exe -NoProfile -ExecutionPolicy Bypass -Command `"Start-Process powershell.exe -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File `\""$CelStarter`\""' -Verb RunAs`""
    Set-ItemProperty -Path $RunOnceKulcs -Name "*UserResetWinStarter" -Value $ParancsSor -Force
    Write-Host "Beallitva: A Starter.ps1 atmasolva az Asztalra es automatikusan elindul a kovetkezo belepeskor." -ForegroundColor Green
}
else {
    Write-Host "Automatikus inditas kihagyva. Az OldAcc_Delete.ps1 az Asztalrol kezzel indithato." -ForegroundColor Gray
}

# --- 3. LÉPÉS: KIJELENTKEZÉS A FELHASZNÁLÓVÁLASZTÓ KÉPERNYŐRE ---
Write-Host "`n5 masodperc mulva kijelentkezes a felhasznalovalaszto kepernyore..." -ForegroundColor Yellow
Write-Host "Uj fiok: $AlapertelmezettUjFiok | Jelszo: $AlapertelmezettJelszo" -ForegroundColor Yellow
Start-Sleep -Seconds 5

logoff.exe
