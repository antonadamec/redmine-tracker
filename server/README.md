# Firemný server

Webová aplikácia pre firmy, ktorú si prevádzkujete sami: kontá, firmy a administrácia.
Laravel a MySQL v Dockeri. Meranie času na webe a prihlásenie z appky pre Windows
na ňom zatiaľ nie sú, dovtedy používajte appku ako doteraz.

## Spustenie

Treba Docker s Compose.

```sh
cd server
docker compose up -d --build
docker compose logs app        # vypíše inštalačný kód
```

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

| Premenná | Význam |
| --- | --- |
| `TRACKER_URL` | Verejná adresa. Odkazy a pozvánky vedú na ňu. |
| `TRACKER_LISTEN` | Kde server počúva, predvolene `127.0.0.1:8080`. |
| `TRUSTED_PROXIES` | Adresy proxy, ktorým server verí. Pri https predvolene súkromné siete. |
| `APP_KEY` | Vlastný šifrovací kľúč namiesto vytvoreného. |

### Záloha

Zálohujte databázu aj šifrovací kľúč, každé inde. Bez kľúča sa zo zálohy nedajú prečítať
šifrované údaje, napríklad dvojfázové overenie.

```sh
docker compose exec db sh -c 'mysqldump --no-tablespaces -utracker -p"$(cat /run/tracker-db/password)" tracker' > zaloha.sql
docker compose exec app cat /data/app.key > app.key
```

Aktualizácia: `git pull` a `docker compose up -d --build`. Databáza sa upraví sama.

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
| Zamestnanec | Vidí svoje firmy. |
| Správca firmy | Zamestnanci, roly, pozvánky, kľúč a nastavenia svojej firmy. Heslo a overenie obnoví len kontu, ktoré patrí iba do nej. |
| Správca servera | Registrácia, zoznam firiem a pozastavenie firmy. Dovnútra cudzej firmy nevidí. |

Z konzoly (`docker compose exec app php artisan …`):

| Príkaz | |
| --- | --- |
| `tracker:heslo e-mail` | Odkaz na nové heslo, s `--bez-2fa` vypne aj overenie. |
| `tracker:spravca e-mail` | Pridá správcu servera, s `--odobrat` ho odoberie. |

## Čo príde ďalej

1. API s dlhodobým prihlásením pre appky, tracker na `/`, prepínanie firiem, kľúč Redmine
   a nastavenie Firebase. Záznamy firmy budú v MySQL, Firebase bude voliteľný a prenesie
   len správu, že sa niečo zmenilo. Kľúč Redmine bude na serveri zašifrovaný a do Firebase
   nepôjde. „Správu firmy“ v appke nahradí `/admin`.
2. Prihlásenie cez Microsoft, Google a vlastného poskytovateľa. Nastavuje sa pre firmu,
   preto smie pustiť len do nej, nie do celého konta.
3. Kubernetes a hotový obraz na stiahnutie.

## Vývoj

```sh
composer install
php artisan test        # v pamäti cez SQLite, v CI na MySQL
vendor/bin/pint         # formátovanie
```
