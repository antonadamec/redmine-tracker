#!/bin/sh
set -e

# Heslo databázy môže prísť zo súboru (Docker a Kubernetes secrets).
if [ -n "$DB_PASSWORD_FILE" ]; then
    DB_PASSWORD="$(cat "$DB_PASSWORD_FILE")"
    export DB_PASSWORD
fi

# Kľúč, ktorým server šifruje tajomstvá. Bez APP_KEY si vytvorí vlastný a uloží
# ho mimo databázy, aby samotná záloha databázy tajomstvá neprezradila.
if [ -z "$APP_KEY" ]; then
    key=/data/app.key
    if [ ! -s "$key" ]; then
        (umask 077 && php artisan key:generate --show --no-ansi > "$key.new" && mv "$key.new" "$key")
        echo "Vytvoril sa šifrovací kľúč servera $key. Zálohujte ho."
    fi
    APP_KEY="$(cat "$key")"
    export APP_KEY
fi

# Podpisuje prístup k oznamom o zmenách, server a PHP ho musia mať rovnaký.
LIVE_KEY="$(printf 'live|%s' "$APP_KEY" | sha256sum | cut -d ' ' -f 1)"
export LIVE_KEY

php artisan config:cache --quiet
php artisan tracker:start
exec "$@"
