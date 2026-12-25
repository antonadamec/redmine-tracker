# Redmine Tracker

Appka pre Windows a web na trackovanie času nad Redmine. Čas sa meria a upravuje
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
- Export celého mesiaca do PDF, Excelu a CSV za všetky alebo len za vybrané úlohy.
- Voliteľná okamžitá synchronizácia časovača, neodoslaného času, neprítomností a nastavení
  medzi vlastnými počítačmi cez vlastnú databázu Firebase.
- Webová verzia pre jednotlivca aj pre celú firmu so správou používateľov.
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

## Export

Na obrazovke Export sa vyberie mesiac a úlohy: všetky, všetky okrem niektorých, alebo len
vybrané. Súbor obsahuje záznamy z appky aj z Redmine, každý raz, a pri každom je stav
(Odoslané, Z Redmine, Na odoslanie). Bežiaci časovač, možné duplicity a neprítomnosti
zapísané len v appke v ňom nie sú.

- **PDF:** súčty podľa úloh a záznamy po dňoch, na tlač alebo poslanie.
- **Excel:** hárky Záznamy a Podľa úloh. Dátumy, časy a trvania sú skutočné hodnoty, súčet
  sa prispôsobí filtru.
- **CSV:** UTF-8, oddelené bodkočiarkou, s desatinnou čiarkou, ako to čaká slovenský Excel.

Windows sa spýta, kam súbor uložiť, prehliadač ho stiahne.

## Webová verzia

Je to tá istá appka v prehliadači, záznamy sú v jeho úložisku. Prehliadač ho môže časom
vymazať, preto je dobré zapnúť synchronizáciu. Oproti Windows nemá ikonu v lište, globálnu
skratku ani sledovanie nečinnosti a zamknutia. Otvorená môže byť len na jednej karte.
API kľúč ostáva v prehliadači, na cudzom počítači ho nezadávajte.

### Zverejnenie

- **GitHub Pages:** v nastaveniach repozitára „Pages“ zvoľte Source „GitHub Actions“. Každé
  zlúčenie do `main` potom web zverejní.
- **Vlastný server:** z Releases rozbaľte `RedmineTracker-x.y.z-web.zip` do ľubovoľného
  priečinka, ktorý server ponúka cez https.

### Povolenie v Redmine (CORS)

Redmine samo volania z iných webových adries nepovoľuje. Appka to pri teste pripojenia
rozozná a napíše. Sú dve možnosti:

- Dať web na tú istú adresu ako Redmine, napríklad `https://redmine.priklad.sk/tracker/`.
  Vtedy netreba nič povoľovať.
- Povoliť adresu webu na serveri pred Redmine, napríklad v nginx:

```nginx
# do bloku http
map $http_origin $tracker_origin {
  "https://web.priklad.sk" $http_origin;
}

# do bloku location, ktorý vedie na Redmine
add_header Access-Control-Allow-Origin $tracker_origin always;
add_header Access-Control-Allow-Headers "X-Redmine-API-Key, Content-Type" always;
add_header Access-Control-Allow-Methods "GET, POST, OPTIONS" always;
add_header Vary Origin always;
if ($request_method = OPTIONS) { return 204; }
```

### Celofiremné použitie

Firma má jednu spoločnú databázu Firebase. Nastaví ju správca, ostatní sa len prihlásia.

1. Správca otvorí web, Nastavenia, Synchronizácia, „Celofiremné použitie“, „Zakladám
   firemnú databázu“ a prejde návod vedľa.
2. V konzole Firebase sa zapíše medzi správcov (`admins/{jeho ID}: true`). Appka mu ID
   ukáže. Prvého správcu z appky pridať nejde, inak by sa ním mohol stať ktokoľvek.
3. Na záložke „Správa firmy“ zapne celofiremné použitie, pridá používateľov a pošle im
   odkaz. Firebase im pošle e-mail na nastavenie hesla.
4. Používateľ odkaz otvorí na webe, alebo ho vloží v appke pre Windows, a prihlási sa.

Kto má web na vlastnom serveri, môže odkaz uložiť vedľa appky do súboru `firma.txt`. Potom
stačí otvoriť adresu webu.

Appka neukazuje čas kolegov nikomu, ani správcovi. Kto má prístup do konzoly Firebase,
sa k údajom v databáze dostane.

## Firemný server

V priečinku [server](server/README.md) je vlastný server pre firmy: kontá, viac firiem,
administrácia, tracker na webe a synchronizácia. Appka pre Windows sa naň prihlási
v Nastaveniach na záložke Firemný server a prepína firmy v hornej lište. Netreba k nemu Firebase ani
CORS. Spustí sa cez Docker Compose alebo v Kubernetes z hotového obrazu. Bez servera funguje appka
ako doteraz.

## Synchronizácia medzi počítačmi

Predvolene je vypnutá a všetko ostáva v počítači. Zapína sa v Nastaveniach na záložke
Synchronizácia, kde je aj návod po krokoch na vytvorenie vlastnej databázy Firebase
Realtime Database a pravidlá na skopírovanie. Appka v sebe nemá žiadnu databázu ani kľúč.

- Synchronizujú sa záznamy (úloha, čas, aktivita, komentár, stav), neprítomnosti a ich typy
  s úlohami, pracovný fond, vlastné dni voľna, obľúbené úlohy a nastavenia: vzhľad,
  nečinnosť, predvolená aktivita a výpočet zostatku.
- V každom počítači zvlášť ostáva adresa a API kľúč Redmine, prihlásenie do Firebase,
  skratka, lišta, spustenie po štarte a filter úloh.
- Zmeny prichádzajú hneď cez otvorené spojenie s databázou. Ak vypadne, appka sa pýta každých
  20 sekúnd a spojenie obnoví.
- Beží naraz len jeden časovač. Nečinnosť a zamknutie sleduje počítač, na ktorom sa naposledy
  pracovalo. Prehliadač vidí len prácu vo vlastnej karte: kto pracuje na počítači bez appky
  pre Windows, nech na karte aspoň raz klikne, časovač potom iný počítač nezastaví.
- Nastavenia z prvého pripojeného počítača preberú aj ďalšie. Zmena toho istého nastavenia
  na dvoch miestach naraz: platí neskôr odoslaná.
- Pri zmene toho istého záznamu na dvoch miestach platí neskoršia úprava, úprava vyhrá nad
  zmazaním a odoslaný záznam sa už nemení.
- Pred odoslaním do Redmine si počítač záznam obsadí, takže ho nepošlú dva naraz.
- Heslo sa neukladá, obnovovací token je v zabezpečenom úložisku Windows.

Štruktúra databázy je rovnaká pre súkromné aj celofiremné použitie. Kým v nej nie je
`company`, je súkromná:

```
users/{uid}/entries/{uid záznamu}   záznamy, prístup má len ich vlastník
users/{uid}/settings/{kľúč}         spoločné nastavenia, fond a neprítomnosti
users/{uid}/signal                  čas poslednej zmeny, zariadenia ho počúvajú
admins/{uid}: true                  správcovia, prvý sa dopĺňa v konzole Firebase
members/{uid}                       e-mail a či má prístup, vidí ich len správca
company/config                      názov firmy a adresa Redmine, mení ich správca
```

## Vývoj

Treba Flutter 3.50.4 a Visual Studio 2022 s balíkom „Desktop development with C++“
vrátane súčasti „C++ ATL“.

```sh
flutter pub get
flutter run -d windows            # spustenie
flutter analyze && flutter test   # kontrola
flutter build windows --release   # build do build\windows\x64\runner\Release
dart run tool/web/build.dart      # web do build\web, stiahne aj SQLite pre prehliadač
```

Inštalátor (treba [Inno Setup](https://jrsoftware.org/isinfo.php)):

```sh
iscc /DAppVersion=0.6.0 /DSource=%CD%\build\windows\x64\runner\Release installer\redmine_tracker.iss
```

Po zmene tabuliek v `lib/data/database.dart` spustite `dart run build_runner build`.
Testy bežia aj na Linuxe (treba `libgtk-3-dev libx11-dev libxi-dev`), Redmine je v nich
vždy len napodobnený. `integration_test` spúšťa skutočnú appku a mení uložený kľúč, preto
patrí len do CI.

Synchronizácia sa dá vyskúšať proti emulátoru Firebase (treba Node.js a Java 25):

```sh
dart run tool/firebase/write_rules.dart
cd tool/firebase
npx firebase-tools emulators:exec --project demo-tracker "cd ../.. && flutter test --concurrency=1 test/device_sync_test.dart test/company_test.dart"
```

S premennou prostredia `FIREBASE_EMULATOR=1`, inak testy použijú napodobnený Firebase v pamäti.

### Štruktúra

```
lib/domain      čisté pravidlá: formáty, sviatky, zostatok, duplicity
lib/data        databáza (drift, SQLite)
lib/export      výkaz za mesiac a jeho zápis do PDF, Excelu a CSV
lib/firebase    klient Firebase cez REST a pravidlá databázy
lib/redmine     klient Redmine REST API
lib/server      klient firemného servera, konto a prepínanie firiem
lib/services    časovač, záznamy, odosielanie, načítanie z Redmine, synchronizácia, stav appky
lib/platform    rozhranie Desktop, jeho implementácia pre Windows a pre prehliadač
lib/start       spustenie na Windows a na webe
lib/ui          obrazovky a dialógy
windows/runner  okno, udalosti zamknutia a uspania
installer       inštalátor a jeho skúška
server          firemný server (Laravel)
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
| `shared_values` | Spoločné nastavenia z poslednej synchronizácie, zmena sa zistí porovnaním. |

Odoslanie: záznam sa najprv označí ako `sending`, `POST` sa pošle práve raz. Ak odpoveď
nepríde, appka hľadá záznam v Redmine a `POST` nikdy sama neopakuje.

### Vydanie

Zvýšte `version` v `pubspec.yaml`. Po zlúčení do `main` GitHub Actions zostaví inštalátor
a web a založí vydanie `vX.Y.Z`. Druhé číslo rastie s každou novou funkciou.
