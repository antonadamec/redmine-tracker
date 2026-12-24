# Redmine Tracker

Osobná appka pre Windows na trackovanie času nad Redmine. Čas sa meria a upravuje
lokálne, do Redmine odíde až po ručnom potvrdení.

- Úlohy z Redmine s vyhľadávaním a filtrami, obľúbené a naposledy použité, nová úloha.
- Jeden bežiaci časovač, ktorý prežije zatvorenie aj pád appky.
- Záznamy sa dajú upraviť, pridať, rozdeliť, zlúčiť a zmazať, kým nie sú v Redmine.
- Odoslané záznamy sú uzamknuté. Čas zapísaný priamo v Redmine sa načíta len na čítanie
  a appka upozorní na možnú duplicitu.
- Nečinnosť, zamknutie počítača, uspanie a hibernácia zastavia časovač pri poslednej aktivite.
- Denný a mesačný zostatok podľa pracovného fondu, slovenských sviatkov a neprítomností.
- Ikona v lište, globálna skratka, spustenie po štarte Windows, svetlý a tmavý režim.

## Inštalácia

Z [Releases](https://github.com/antonadamec/redmine-tracker/releases) stiahnite
`RedmineTracker-x.y.z-setup.exe`. Inštaluje sa pre jedného používateľa, bez práv správcu.
Inštalátor nie je podpísaný, preto môže Windows SmartScreen pri prvom spustení ukázať
varovanie (Ďalšie informácie, Napriek tomu spustiť).

Po spustení zadajte v Nastaveniach adresu Redmine a svoj API kľúč (v Redmine na stránke
Môj účet). Správca musí mať v Redmine zapnuté REST API.

## Kde sú dáta

| Čo | Kde |
| --- | --- |
| Záznamy a nastavenia | `%APPDATA%\antonadamec\Redmine Tracker\tracker.sqlite` |
| API kľúč | zašifrovaný cez zabezpečené úložisko Windows (`flutter_secure_storage`) |

API kľúč sa nezapisuje do databázy ani do logov a posiela sa len na zadanú adresu.
Appka číta iba čas poslednej aktivity klávesnice a myši (`GetLastInputInfo`), nie klávesy,
okná ani obsah obrazovky.

## Vývoj

Treba Flutter 3.50.4 a Visual Studio 2022 s balíkom „Desktop development with C++“
vrátane súčasti „C++ ATL“.

```sh
flutter pub get
flutter run -d windows            # spustenie
flutter analyze && flutter test   # kontrola
flutter build windows --release   # build do build\windows\x64\runner\Release
```

Inštalátor (treba [Inno Setup](https://jrsoftware.org/isinfo.php)):

```sh
iscc /DAppVersion=0.0.1 /DSource=%CD%\build\windows\x64\runner\Release installer\redmine_tracker.iss
```

Po zmene tabuliek v `lib/data/database.dart` spustite `dart run build_runner build`.
Testy bežia aj na Linuxe (treba `libgtk-3-dev libx11-dev libxi-dev`), Redmine je v nich
vždy len napodobnený. `integration_test` spúšťa skutočnú appku a mení uložený kľúč, preto
patrí len do CI.

### Štruktúra

```
lib/domain      čisté pravidlá: formáty, sviatky, zostatok, duplicity
lib/data        databáza (drift, SQLite)
lib/redmine     klient Redmine REST API
lib/services    časovač, záznamy, odosielanie, načítanie z Redmine, stav appky
lib/platform    rozhranie Desktop a jeho implementácia pre Windows
lib/ui          obrazovky a dialógy
windows/runner  okno, udalosti zamknutia a uspania
installer       inštalátor a jeho skúška
```

### Dátový model

| Tabuľka | Obsah |
| --- | --- |
| `time_entries` | Lokálne záznamy. Najviac jeden bez konca (beží). Stav `draft`, `sending`, `verifying`, `failed`, `sent`. Odoslané chráni trigger proti zmene aj zmazaniu. |
| `remote_entries`, `synced_months` | Kópia mojich záznamov z Redmine a kedy sa mesiac načítal. |
| `separated_pairs` | Dvojice, o ktorých používateľ povedal, že to nie je duplicita. |
| `entry_changes` | Čo sa kedy zmenilo, pre budúcu synchronizáciu zariadení. |
| `issues` | Naposledy videné úlohy, obľúbené. |
| `fund_versions`, `absence_types`, `absences`, `custom_holidays` | Pracovný fond a neprítomnosti. |
| `prefs` | Nastavenia (bez API kľúča). |

Odoslanie: záznam sa najprv označí ako `sending`, `POST` sa pošle práve raz. Ak odpoveď
nepríde, appka hľadá záznam v Redmine a `POST` nikdy sama neopakuje.

### Vydanie

Zvýšte `version` v `pubspec.yaml`. Po zlúčení do `main` GitHub Actions zostaví inštalátor
a založí vydanie `vX.Y.Z`. Druhé číslo rastie s každou novou funkciou.
