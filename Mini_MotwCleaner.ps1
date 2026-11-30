# --- CÉLMAPPA MEGHATÁROZÁSA ---
# Ha fájlként futtatjuk, a saját mappáját ($PSScriptRoot) használja; ha nyitott
# PowerShell ablakba másoljuk be, az aktuális munkakönyvtárat (Get-Location).
$CelMappa = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }

# --- BIZTONSÁGI VÉDELEM RENDSZERKRITIKUS MAPPÁK ELLEN ---
# Megakadályozzuk, hogy véletlenül rendszerkönyvtárakban vagy a C:\ gyökerében fusson.
$TiltottUtvonalak = @("$env:SystemRoot", "$env:ProgramFiles", "${env:ProgramFiles(x86)}", "$env:ProgramData", "C:\")
if ($TiltottUtvonalak -contains $CelMappa.TrimEnd('\')) {
    Write-Host "BIZTONSAGI STOP: Rendszerkritikus mappaban vagy meghajto gyokereben ($CelMappa) a futtatas tiltott!" -ForegroundColor Red
    if ($PSScriptRoot) { Pause }
    return
}

Write-Host "Mark of the Web (Zone.Identifier) zarolasok keresese itt: $CelMappa" -ForegroundColor Cyan

$Fajlok = Get-ChildItem -Path $CelMappa -Recurse -File -ErrorAction SilentlyContinue
$Feloldva = 0

foreach ($Fajl in $Fajlok) {
    # Csak azokat a fájlokat dolgozzuk fel, amelyeken ténylegesen van Zone.Identifier adatfolyam
    if (Get-Item -Path $Fajl.FullName -Stream "Zone.Identifier" -ErrorAction SilentlyContinue) {
        Unblock-File -Path $Fajl.FullName -ErrorAction SilentlyContinue
        Write-Host " [FELOLDVA] $($Fajl.Name)" -ForegroundColor Green
        $Feloldva++
    }
}

if ($Feloldva -eq 0) {
    Write-Host "Nem talalhato zarolt fajl ebben a mappaban." -ForegroundColor Gray
}
else {
    Write-Host "`nKesz! Osszesen $Feloldva fajl zarolasa lett eltavolitva." -ForegroundColor Cyan
}

# Csak fájlként futtatva állítjuk meg a konzolt, beillesztésnél nem
if ($PSScriptRoot) { Pause }
