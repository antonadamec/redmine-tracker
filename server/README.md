# Firemný server

Tracker pre firmy, ktorý si prevádzkujete sami: meranie času na webe, server pre appku
na Windows, kontá, firmy a administrácia. Laravel a MySQL v Dockeri.

## Spustenie

Treba Docker s Compose.

```sh
cd server
docker compose up -d --build
docker compose logs app        # vypíše inštalačný kód
```

Prvé zostavenie trvá niekoľko minút, lebo sa zostavuje aj web trackera. Potrebuje celý
repozitár, nielen priečinok `server`, a asi 2 GB pamäte.

Otvorte `http://localhost:8080`. Sprievodca si vypýta kód z konzoly a založí správcu
servera s jeho firmou. Kód platí raz a najviac 24 hodín, nový vypíše
`docker compose exec app php artisan tracker:kod`. Po dokončení sa už sprievodca otvoriť
nedá. Heslo databázy aj šifrovací kľúč si server pri prvom spustení vytvorí sám.

### Vlastná adresa a https

Server počúva len na počítači, na ktorom beží, a https sám nerobí. Pred neho patrí
reverzná proxy. Verejnú adresu zapíšte do súboru `server/.env`:

```sh
TRACKER_URL=https://tracker.priklad.sk
```

Napríklad Caddy, ktorý si certifikát vybaví sám:

```
tracker.priklad.sk {
    reverse_proxy 127.0.0.1:8080
}
```

Ak je pred serverom iná proxy, nesmie zdržiavať odpovede z `/.well-known/mercure`. Je to
trvalo otvorené spojenie, ktorým sa zariadenia hneď dozvedia o zmene. V nginx treba
`proxy_buffering off;` a dlhší `proxy_read_timeout`. Bez toho sa zmeny prejavia do
20 sekúnd.

| Premenná | Význam |
| --- | --- |
| `TRACKER_URL` | Verejná adresa. Odkazy a pozvánky vedú na ňu. |
| `TRACKER_LISTEN` | Kde server počúva, predvolene `127.0.0.1:8080`. |
| `TRUSTED_PROXIES` | Adresy proxy, ktorým server verí. Pri https predvolene súkromné siete. |
| `APP_KEY` | Vlastný šifrovací kľúč namiesto vytvoreného. |

### Záloha

Zálohujte databázu aj šifrovací kľúč, každé inde. Bez kľúča sa zo zálohy nedajú prečítať
šifrované údaje: dvojfázové overenie a API kľúče Redmine.

```sh
docker compose exec db sh -c 'mysqldump --no-tablespaces -utracker -p"$(cat /run/tracker-db/password)" tracker' > zaloha.sql
docker compose exec app cat /data/app.key > app.key
```

Aktualizácia: `git pull` a `docker compose up -d --build`. Databáza sa upraví sama.

## Meranie času

- **Na webe** je tracker prihláseného človeka na úvodnej adrese.
- **V appke pre Windows** sa prihlasuje v Nastaveniach na záložke Firemný server. Zadá sa adresa
  servera, otvorí sa prehliadač a tam sa prihlásenie potvrdí. Appka heslo nikdy nevidí.
  Prihlásenie platí, kým sa appka používa, a skončí po 180 dňoch bez použitia. Zariadenia
  sa dajú odhlásiť v „Moje konto“, zmena hesla odhlási všetky.
- **Firmy** sa prepínajú v hornej lište. Každá má vlastné záznamy, časovač, nastavenia aj
  Redmine. V appke pre Windows ostáva aj súkromné použitie bez servera.
- **Redmine:** adresu nastaví správca firmy, svoj API kľúč zadá každý sám. Bez kľúča sa
  dá čas merať, ale úlohy sa nenačítajú a nič sa nedá odoslať. Kľúč je v databáze
  zašifrovaný a Redmine volá server, preto na Redmine netreba povoľovať CORS. Pri zmene
  adresy Redmine sa kľúče zmažú a každý zadá nový.
- **Redmine vo vnútornej sieti** musí povoliť správca servera, inak by si ktorákoľvek
  zaregistrovaná firma mohla cez server prezerať vašu sieť. Zoznam povolených adries je
  v administrácii servera. Adresu, ktorú uloží sám pre svoju firmu, tým povolí.
- **Záznamy a nastavenia** sú v MySQL. Správca firmy čas kolegov nevidí.
- **Firebase** je voliteľný. Server posiela oznamy o zmenách sám. Ak správca firmy pripojí
  vlastnú databázu Firebase, idú cez ňu. Prenáša sa len to, že sa niečo zmenilo, nikdy
  záznamy ani kľúče.
- Po odhlásení v trackeri sa údaje firiem z prehliadača zmažú. Odhlásenie na stránke konta
  alebo administrácie ich v prehliadači nechá, na cudzom počítači sa preto odhláste
  v trackeri.

## Firemné prihlásenie (Microsoft, Google, vlastné)

Nastaví ho správca firmy na `/admin` v časti Firemné prihlásenie, kde je aj postup. Funguje
s Microsoft Entra ID, Google Workspace a s poskytovateľom, ktorý vie OpenID Connect,
napríklad Keycloak. Na serveri musí byť nastavená `TRACKER_URL`, Microsoft aj Google
vyžadujú https.

- Zamestnanec použije odkaz firmy, alebo na prihlasovacej stránke zadá jej skratku.
  Prehliadač si firmu potom pamätá. Správca servera môže jednu firmu ponúknuť na
  prihlasovacej stránke každému.
- Nový človek dostane konto bez hesla. Kým správca nezapne „Nových ľudí pustiť hneď“, čaká na
  schválenie.
- **Pustí vždy len do tejto firmy.** Poskytovateľa určuje jej správca, preto cez neho nejde
  otvoriť iné firmy toho istého človeka, správu servera, zmenu hesla ani overenia. Platí to aj
  pre appku, ktorú človek takto potvrdí. Kto meria čas pre viac firiem v jednej appke, prihlási
  sa e-mailom a heslom.
- Kto už konto má, raz sa prihlási heslom a prepojenie potvrdí. Zhodný e-mail nestačí.
- Dvojfázové overenie pri firemnom prihlásení rieši poskytovateľ.
- Zrušenie konta u poskytovateľa neodhlási appku, ktorá už prihlásená je. Človeku, ktorý
  odišiel, preto pozastavte prístup aj v zozname zamestnancov.
- Poskytovateľa vo vnútornej sieti musí povoliť správca servera, rovnako ako Redmine.

## Ako to funguje

- **Konto** má človek jedno a môže patriť do viacerých firiem, v každej s inou rolou.
- **Firma** je oddelené prostredie. Založí ju registrácia, ktorú správca servera môže vypnúť.
- **Kľúčom firmy** sa dá požiadať o pripojenie. Prístup dá až správca firmy. Kľúč sa dá
  vymeniť a pripojených ľudí sa to nedotkne.
- **Pozvánka** je jednorazový odkaz na 7 dní. Server neposiela e-maily, odovzdá ju správca.
- **Dvojfázové overenie** funguje s Microsoft Authenticator, Google Authenticator a inými
  (TOTP) a má osem záložných kódov.
- **Administrácia** je len na webe, na `/admin`.

| Kto | Čo smie |
| --- | --- |
| Zamestnanec | Meria svoj čas a vidí svoje firmy. |
| Správca firmy | Zamestnanci, roly, pozvánky, kľúč a nastavenia svojej firmy. Heslo a overenie obnoví len kontu, ktoré patrí iba do nej. |
| Správca servera | Registrácia, zoznam firiem, pozastavenie firmy, povolené vnútorné adresy a firma ponúknutá pri prihlásení. Dovnútra cudzej firmy nevidí. |

Z konzoly (`docker compose exec app php artisan …`):

| Príkaz | |
| --- | --- |
| `tracker:heslo e-mail` | Odkaz na nové heslo, s `--bez-2fa` vypne aj overenie. |
| `tracker:spravca e-mail` | Pridá správcu servera, s `--odobrat` ho odoberie. |

## Čo príde ďalej

Kubernetes a hotový obraz na stiahnutie.

## Vývoj

```sh
composer install
php artisan test        # v pamäti cez SQLite, v CI na MySQL
vendor/bin/pint         # formátovanie
```
