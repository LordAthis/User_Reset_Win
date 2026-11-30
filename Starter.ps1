# --- AUTOMATIKUS JOGOSULTSÁGEMELÉS ---
# Ha a szkript nem rendszergazdai módban indult, újraindítjuk emelt jogosultsággal.
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

# --- KONFIGURÁCIÓ BETÖLTÉSE (JSON) ---
# Megpróbáljuk beolvasni a config.json fájlt (akár az Asztalról, akár a szkript mappájából);
# ha nincs jelen, biztonságos alapértékkel folytatjuk.
$AktualisMappa = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$ConfigUtvonal = Join-Path -Path $AktualisMappa -ChildPath "config.json"
$AlapertelmezettFiok = "User1"

if (Test-Path -Path $ConfigUtvonal) {
    try {
        $Config = Get-Content -Path $ConfigUtvonal -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($Config.UjFelhasznalonev) {
            $AlapertelmezettFiok = [string]$Config.UjFelhasznalonev
        }
    }
    catch {
        Write-Host "FIGYELEM: A config.json nem olvashato, az alapertelmezett fioknev lesz hasznalva: $AlapertelmezettFiok" -ForegroundColor Yellow
    }
}

$MegtartandoFiok = $AlapertelmezettFiok

# --- PROFIL ELLENŐRZÉS (VÁLASZTHATÓ FELÜLBÍRÁLÁSSAL) ---
# Alapértelmezettként a beállított/várt fiókot ellenőrzi; ha eltér az aktuális
# felhasználótól, rákérdez, hogy biztosan ebben a profilban kívánja-e futtatni.
if ($env:USERNAME -ne $MegtartandoFiok) {
    Write-Host "FIGYELEM! Jelenleg a(z) '$env:USERNAME' fiokban vagy bejelentkezve, nem a vart '$MegtartandoFiok' fiokban!" -ForegroundColor Yellow
    $InditasValasz = Read-Host "Biztosan a jo profilban vagy, es kivanod futtatni a szkriptet a(z) '$env:USERNAME' fiok megtartasaval? (i/n)"

    if ($InditasValasz -eq "i" -or $InditasValasz -eq "I") {
        $MegtartandoFiok = $env:USERNAME
        Write-Host "Megtartando fiok beallitva erre: $MegtartandoFiok" -ForegroundColor Green
    }
    else {
        Write-Host "Elobb lepj be a megfelelo fiokba, es onnan futtasd ezt a szkriptet!" -ForegroundColor Red
        Pause
        exit
    }
}

# --- 1. RÉGI FELHASZNÁLÓI FIÓKOK ÉS PROFILOK TÖRLÉSE (% KIJELZÉSSEL) ---
# A beépített rendszerfiókokat és a megtartandó fiókot kizárjuk a törlésből.
Write-Host "`n1. Regi felhasznaloi fiokok es profilok torlese..." -ForegroundColor Cyan
$RendszerFiokok = @("Administrator", "Rendszergazda", "Guest", "Vendeg", "DefaultAccount", "WDAGUtilityAccount", $MegtartandoFiok)
$TorlendoFiokok = @(Get-LocalUser | Where-Object { $_.Name -notin $RendszerFiokok })
$OsszesTorlendo = $TorlendoFiokok.Count

if ($OsszesTorlendo -eq 0) {
    Write-Host "   [100%] Nincs torlendo regi felhasznaloi fiok." -ForegroundColor Green
}
else {
    $AktualisSorszam = 0

    foreach ($Fiok in $TorlendoFiokok) {
        $AktualisSorszam++
        $ElotteSzazalek = [math]::Round((($AktualisSorszam - 1) / $OsszesTorlendo) * 100)
        Write-Host "   [$ElotteSzazalek%] Torles folyamatban ($AktualisSorszam/$OsszesTorlendo): $($Fiok.Name)..." -ForegroundColor Yellow

        # Felhasználói profil (mappák, AppData, beállítások) eltávolítása CIM/WMI segítségével
        $Profil = Get-CimInstance -ClassName Win32_UserProfile | Where-Object { $_.SID -eq $Fiok.SID.Value }
        if ($Profil) {
            Remove-CimInstance -InputObject $Profil -ErrorAction SilentlyContinue
            Write-Host "    - Profil es mappak torolve." -ForegroundColor Gray
        }

        # Maga a helyi felhasználói fiók törlése
        Remove-LocalUser -Name $Fiok.Name -ErrorAction SilentlyContinue
        $UtanaSzazalek = [math]::Round(($AktualisSorszam / $OsszesTorlendo) * 100)
        Write-Host "    - [$UtanaSzazalek%] Fiok eltavolitva a rendszerbol: $($Fiok.Name)" -ForegroundColor Green
    }
}

# --- 2. LOMTÁR ÜRÍTÉSE ---
Clear-RecycleBin -Force -ErrorAction SilentlyContinue
Write-Host "2. Lomtar kiuritve." -ForegroundColor Green

# --- 3. BEJELENTKEZŐ KÉPERNYŐ ÜZENET TÖRLÉSE ---
# Eltávolítjuk a NewAcc.ps1 által beállított ideiglenes jelszó-emlékeztetőt,
# hogy az új tulajdonosnál már ne jelenjen meg.
Write-Host "3. Bejelentkezo kepernyo emlekezteto torlese..." -ForegroundColor Cyan
$RegPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System"
Set-ItemProperty -Path $RegPath -Name "legalnoticecaption" -Value "" -ErrorAction SilentlyContinue
Set-ItemProperty -Path $RegPath -Name "legalnoticetext" -Value "" -ErrorAction SilentlyContinue
Write-Host "   Bejelentkezo kepernyo visszaallitva alaphelyzetbe." -ForegroundColor Green

# --- 4. KÖTELEZŐ JELSZÓVÁLTOZTATÁS BEÁLLÍTÁSA ---
# A /logonpasswordchg:yes kapcsoló beállítja, hogy a fiók következő bejelentkezéskor
# köteles legyen új jelszót megadni (és a Windows mindaddig kéri, amíg meg nem történik).
Write-Host "4. Kotelezo jelszovaltoztatas beallitasa kovetkezo belepeshez..." -ForegroundColor Cyan
net user $MegtartandoFiok /logonpasswordchg:yes | Out-Null
Write-Host "   Beallitva! A kovetkezo belepeskor a Windows uj jelszot fog kerni." -ForegroundColor Green

Write-Host "`n========================================================" -ForegroundColor Cyan
Write-Host "   ALAPFOLYAMAT KESZ! Minden regi adat torolve lett." -ForegroundColor Green
Write-Host "========================================================`n" -ForegroundColor Cyan

# --- 5. HÁTTÉRTÁR TÍPUSÁNAK LEKÉRDEZÉSE (SSD / HDD) ÉS OPTIMALIZÁLT TISZTÍTÁS ---
# Lekérdezzük a C: meghajtó mögötti fizikai lemezt (Get-PhysicalDisk).
# Ha SSD (vagy NVMe / 0 RPM), akkor nem koptatjuk cipher /w:C írással, hanem
# az SSD-optimalizált TRIM (Optimize-Volume -ReTrim) parancsot futtatjuk.
$EzSSD = $false
$LemezTipusSzoveg = "HDD (hagyomanyos merevlemez)"

try {
    $Particio = Get-Partition -DriveLetter C -ErrorAction Stop
    $FizikaiLemez = Get-PhysicalDisk | Where-Object { $_.DeviceId -eq $Particio.DiskNumber }

    if ($FizikaiLemez) {
        if ($FizikaiLemez.MediaType -eq "SSD" -or $FizikaiLemez.BusType -eq "NVMe" -or $FizikaiLemez.SpindleSpeed -eq 0) {
            $EzSSD = $true
            $LemezTipusSzoveg = "SSD ($($FizikaiLemez.BusType))"
        }
        else {
            $LemezTipusSzoveg = "$($FizikaiLemez.MediaType) ($($FizikaiLemez.BusType))"
        }
    }
}
catch {
    Write-Host "FIGYELEM: A C: meghajto tipusa nem kerdezheto le automatikusan, HDD mod lesz hasznalva." -ForegroundColor Yellow
}

Write-Host "5. Hattertar ellenorzese: A C: meghajto tipusa -> $LemezTipusSzoveg" -ForegroundColor Cyan

if ($EzSSD) {
    $SsdValasz = Read-Host "SSD eszlelve! Szeretned lefuttatni az SSD-optimalizalt TRIM tisztitast (Optimize-Volume -DriveLetter C -ReTrim)? Gyors es kimeli az SSD-t. (i/n)"

    if ($SsdValasz -eq "i" -or $SsdValasz -eq "I") {
        Write-Host "`nSSD TRIM optimalizalas es szabad blokkok uritese elindult..." -ForegroundColor Yellow
        Optimize-Volume -DriveLetter C -ReTrim -Verbose
        Write-Host "`nAz SSD TRIM tisztitas befejezodott!" -ForegroundColor Green
    }
    else {
        Write-Host "`nAz SSD TRIM tisztitas kihagyva." -ForegroundColor Gray
    }
}
else {
    $CipherValasz = Read-Host "HDD eszlelve! Szeretned lefuttatni a szabad tarhely biztonsagos felulirasat (cipher /w:C)? Ez eltavolitja a visszaallithato adatnyomokat, de hosszu ideig tarthat. (i/n)"

    if ($CipherValasz -eq "i" -or $CipherValasz -eq "I") {
        Write-Host "`nUres tarhely felulirasa elindult (cipher /w:C). Ne zard be az ablakot, amig vegez!" -ForegroundColor Yellow
        cipher /w:C
        Write-Host "`nA biztonsagos torles befejezodott!" -ForegroundColor Green
    }
    else {
        Write-Host "`nA tarhely felulirasa kihagyva." -ForegroundColor Gray
    }
}

# --- 6. ÖNMEGSEMMISÍTÉS (SZKRIPT TÖRLÉSE) ---
$OnTorles = Read-Host "`nSzeretned, hogy ez a szkript most torolje onmagat? (i/n)"

if ($OnTorles -eq "i" -or $OnTorles -eq "I") {
    Write-Host "Szkript torlese es kilepes..." -ForegroundColor Yellow
    Start-Process cmd.exe -ArgumentList "/c timeout /t 2 /nobreak >nul & del /f /q `"$PSCommandPath`"" -WindowStyle Hidden
    exit
}
else {
    Write-Host "`nA szkript megmaradt. A gep keszen all az atadasra!" -ForegroundColor Cyan
    Pause
}
