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
