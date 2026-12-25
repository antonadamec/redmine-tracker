# Redmine Tracker

Osobná appka pre Windows na trackovanie času nad Redmine. Čas sa meria a upravuje
lokálne, do Redmine odíde až po ručnom potvrdení.

- Úlohy z Redmine s vyhľadávaním a filtrami, obľúbené a naposledy použité, nová úloha.
- Jeden bežiaci časovač, ktorý prežije zatvorenie aj pád appky.
- Číslo úlohy ju všade otvorí v prehliadači.
- Záznamy sa dajú upraviť, pridať, rozdeliť, zlúčiť a zmazať, kým nie sú v Redmine.
- Odoslané záznamy sú uzamknuté. Čas zapísaný priamo v Redmine sa načíta len na čítanie
  a appka upozorní na možnú duplicitu. Ak je v komentári čas v tvare
  `rmapp:text;12:30:00-13:30:00`, ukáže sa ako od–do.
- Koniec môže byť aj nasledujúci deň. Čas cez polnoc sa uloží ako dva záznamy a dĺžku nad
  12 hodín treba potvrdiť.
- Nečinnosť, zamknutie počítača, uspanie a hibernácia zastavia časovač pri poslednej aktivite.
- Neprítomnosť sa dá zapisovať do úlohy v Redmine, pri každom type sa volí iná úloha.
- Denný a mesačný zostatok podľa pracovného fondu, slovenských sviatkov a neprítomností.
- Voliteľná synchronizácia neodoslaného času a časovača medzi vlastnými počítačmi cez
  vlastnú databázu Firebase.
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

## Synchronizácia medzi počítačmi

Predvolene je vypnutá a všetko ostáva v počítači. Zapína sa v Nastaveniach na záložke
Synchronizácia, kde je aj návod po krokoch na vytvorenie vlastnej databázy Firebase
Realtime Database a pravidlá na skopírovanie. Appka v sebe nemá žiadnu databázu ani kľúč.

- Synchronizujú sa záznamy: úloha, čas, aktivita, komentár a stav. Neprítomnosti, pracovný
  fond a nastavenia ostávajú v každom počítači zvlášť. API kľúč z Redmine sa neposiela.
- Beží naraz len jeden časovač. Nečinnosť sleduje počítač, na ktorom sa spustil.
- Pri zmene toho istého záznamu na dvoch miestach platí neskoršia úprava, úprava vyhrá nad
  zmazaním a odoslaný záznam sa už nemení.
- Pred odoslaním do Redmine si počítač záznam obsadí, takže ho nepošlú dva naraz.
- Heslo sa neukladá, obnovovací token je v zabezpečenom úložisku Windows.

Štruktúra databázy je pripravená aj na jednu spoločnú databázu pre firmu:

```
users/{uid}/entries/{uid záznamu}   záznamy, prístup má len ich vlastník
admins/{uid}: true                  správcovia, dopĺňajú sa len v konzole Firebase
company/…                           firemné nastavenia, mení ich správca (zatiaľ nevyužité)
```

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
iscc /DAppVersion=0.2.0 /DSource=%CD%\build\windows\x64\runner\Release installer\redmine_tracker.iss
```

Po zmene tabuliek v `lib/data/database.dart` spustite `dart run build_runner build`.
Testy bežia aj na Linuxe (treba `libgtk-3-dev libx11-dev libxi-dev`), Redmine je v nich
vždy len napodobnený. `integration_test` spúšťa skutočnú appku a mení uložený kľúč, preto
patrí len do CI.

Synchronizácia sa dá vyskúšať proti emulátoru Firebase (treba Node.js a Java 25):

```sh
dart run tool/firebase/write_rules.dart
cd tool/firebase
npx firebase-tools emulators:exec --project demo-tracker "cd ../.. && flutter test test/device_sync_test.dart"
```

S premennou prostredia `FIREBASE_EMULATOR=1`, inak testy použijú napodobnený Firebase v pamäti.

### Štruktúra

```
lib/domain      čisté pravidlá: formáty, sviatky, zostatok, duplicity
lib/data        databáza (drift, SQLite)
lib/firebase    klient Firebase cez REST a pravidlá databázy
lib/redmine     klient Redmine REST API
lib/services    časovač, záznamy, odosielanie, načítanie z Redmine, synchronizácia, stav appky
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
| `entry_changes`, `sync_bases` | Zmeny, ktoré ešte nie sú vo Firebase, a verzia, z ktorej lokálny záznam vychádza. |
| `issues` | Naposledy videné úlohy, obľúbené. |
| `fund_versions`, `absence_types`, `absences`, `custom_holidays` | Pracovný fond a neprítomnosti. |
| `prefs` | Nastavenia (bez API kľúča). |

Odoslanie: záznam sa najprv označí ako `sending`, `POST` sa pošle práve raz. Ak odpoveď
nepríde, appka hľadá záznam v Redmine a `POST` nikdy sama neopakuje.

### Vydanie

Zvýšte `version` v `pubspec.yaml`. Po zlúčení do `main` GitHub Actions zostaví inštalátor
a založí vydanie `vX.Y.Z`. Druhé číslo rastie s každou novou funkciou.
