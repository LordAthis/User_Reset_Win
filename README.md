# User_Reset_Win
Windows felhasználói fiókok nullázása, és új létrehozása, régi gépek eladásához!


# Win11-UserReset (Office Megtartásával) - Hamarosan a többi rendszerre is!

PowerShell szkriptcsomag Windows 11 rendszerek átadásához vagy elajándékozásához. Létrehoz egy új helyi rendszergazdai fiókot a `config.json` fájl alapján (így az ékezetes nevek is biztonságosan kezelhetők), megjeleníti az ideiglenes jelszót a bejelentkező képernyőn, törli a régi fiókokat és profilokat, beállítja a kötelező jelszóváltoztatást, és **megtartja az előre telepített Microsoft Office csomagot**.

---

## 1. Letöltési zárolás (Mark of the Web) feloldása

A Windows a letöltött `.ps1` fájlokra `Zone.Identifier` (MOTW) adatfolyamot tesz.

* **A mellékelt `Mini_MotwCleaner.ps1` használata:** futtasd fájlként, vagy másold be a tartalmát egy megnyitott PowerShell ablakba.
* **Egyetlen fájl vagy mappa feloldása PowerShellből:**
  ```powershell
  # Teljes mappa feloldása:
  Get-ChildItem -Path "." -Recurse | Unblock-File

  # Egyetlen fájl feloldása:
  Unblock-File -Path "C:\Utvonal\A\Fajlhoz\1_UjFiok.ps1"
Teljes környezet: MotwCleaner

2. Konfiguráció (config.json)
Szerkeszd a config.json fájlt (UTF-8 kódolással):

JSON


{
  "UjFelhasznalonev": "User1",
  "TeljesNev": "User Anna",
  "Leiras": "Helyi rendszergazdai fiok",
  "Jelszo": "asdfg12345",
  "MasodikSzkriptNev": "2_RegiTorles.ps1",
  "KijelentkezesVarakozasMp": 5,
  "KijelentkezesnelJelszoKiirasa": true
}
3. Futtatási sorrend
Helyezd az 1_UjFiok.ps1, a 2_RegiTorles.ps1 és a config.json fájlokat egy közös mappába (pl. C:\Temp).

Futtasd az 1_UjFiok.ps1 szkriptet rendszergazdaként. A szkript létrehozza a fiókot, beállítja a bejelentkező üzenetet, átmásolja a 2_RegiTorles.ps1 és config.json fájlokat az új fiók Asztalára, majd kijelentkeztet.

Lépj be az új fiókkal, és futtasd az Asztalról a 2_RegiTorles.ps1 szkriptet.

A szkript törli a régi fiókokat és profiljaikat, üríti a Lomtárat, törli a bejelentkező üzenetet, beállítja a kötelező jelszóváltoztatást, majd rákérdez a cipher /w:C futtatására és a szkript önmagának törlésére.
