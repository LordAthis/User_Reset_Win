# User_Reset_Win

Windows felhasználói fiókok nullázása és új fiók létrehozása gépek átadásához vagy értékesítéséhez, az előre telepített **Microsoft Office** csomag megőrzésével.
Win11-UserReset (Office Megtartásával) - Hamarosan a többi rendszerre is!

PowerShell szkriptcsomag Windows rendszerek előkészítéséhez. Létrehoz egy új helyi rendszergazdai fiókot a `config.json` fájl alapján (így az ékezetes nevek is biztonságosan kezelhetők), kiírja az ideiglenes jelszót a bejelentkező képernyőre, törli a régi fiókokat és profilokat, beállítja a kötelező jelszóváltoztatást, és megtartja az előre telepített Office programokat.

---

## 1. Letöltési zárolás (Mark of the Web) feloldása

A Windows az internetről letöltött `.ps1` fájlokra `Zone.Identifier` (MOTW) adatfolyamot tesz, amely blokkolhatja a futtatást.

* **A `Starter.ps1` önálló feloldása:** futtatáskor automatikusan feloldja a saját mappájában lévő `.ps1` és `.json` fájlok `Zone.Identifier` zárolását.
* **A mellékelt `Mini_MotwCleaner.ps1` használata:** futtasd fájlként, vagy másold be a tartalmát egy megnyitott PowerShell ablakba.
* **Egyetlen fájl vagy mappa feloldása PowerShellből:**

```powershell
# Teljes mappa feloldása:
Get-ChildItem -Path "." -Recurse | Unblock-File

# Egyetlen fájl feloldása:
Unblock-File -Path "C:\Utvonal\A\Fajlhoz\Starter.ps1"
```

* **Teljes jobb klikkes (Telepíthető) környezet:** [MotwCleaner](https://github.com/LordAthis/MotwCleaner)

---

## 2. Konfiguráció (`config.json`)

Szerkeszd a `config.json` fájlt **UTF-8** kódolással:

```json
{
  "UjFelhasznalonev": "User1",
  "TeljesNev": "User Anna",
  "Leiras": "Helyi rendszergazdai fiok",
  "Jelszo": "asdfg12345",
  "MasodikSzkriptNev": "OldAcc_Delete.ps1",
  "KijelentkezesVarakozasMp": 5,
  "KijelentkezesnelJelszoKiirasa": true
}
```

---

## 3. Futtatási sorrend

1. Helyezd a `Starter.ps1`, `NewAcc.ps1`, `OldAcc_Delete.ps1`, `Mini_MotwCleaner.ps1` és `config.json` fájlokat egy közös mappába (például `C:\Temp`).
2. Futtasd a `Starter.ps1` fájlt rendszergazdaként. Ez meghívja a `NewAcc.ps1` szkriptet, létrehozza az új fiókot, beállítja a bejelentkező képernyőn megjelenő ideiglenes jelszót, átmásolja az `OldAcc_Delete.ps1` és `config.json` fájlokat az új fiók Asztalára, majd rákérdez, hogy a `Starter.ps1` is másolja-e át magát az új Asztalra és automatikusan elinduljon-e belépéskor (`RunOnce`), végül kijelentkeztet.
3. Lépj be az új fiókkal, és futtasd az `OldAcc_Delete.ps1` szkriptet (ha az automatikus indítást választottad, a folyamat elindul a belépés után).
4. Az `OldAcc_Delete.ps1` százalékos (`%`) kijelzéssel törli a régi fiókokat és profilokat, üríti a Lomtárat, törli a bejelentkező képernyőn lévő emlékeztetőt, beállítja a kötelező jelszóváltoztatást, majd rákérdez a `cipher /w:C` futtatására és a szkript önmagának törlésére.




