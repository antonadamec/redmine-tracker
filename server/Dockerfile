# Zostavuje sa z koreňa repozitára, lebo tracker na webe je tá istá appka ako
# pre Windows: docker build -f server/Dockerfile .
FROM debian:stable-slim AS flutter
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
    && git clone --depth 1 --branch 3.50.4 https://github.com/flutter/flutter /flutter
ENV PATH="/flutter/bin:$PATH"
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter config --no-analytics && flutter precache --web && flutter pub get
COPY assets assets
COPY lib lib
COPY tool/web tool/web
COPY web web
RUN dart run tool/web/build.dart

FROM scratch AS web
COPY --from=flutter /app/build/web /

FROM composer:2 AS vendor
WORKDIR /app
COPY server/composer.json server/composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --ignore-platform-req=ext-pdo_mysql
COPY server .
RUN composer dump-autoload --no-dev --optimize --no-scripts

FROM dunglas/frankenphp:1-php8.4
RUN docker-php-ext-install pdo_mysql \
    && mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
    # Počúva na porte 8080, práva na nízke porty netreba.
    && setcap -r /usr/local/bin/frankenphp
WORKDIR /app
COPY --from=vendor /app .
COPY --from=web / public/tracker/
RUN php artisan package:discover && php artisan route:cache && php artisan view:cache \
    && chown -R www-data:www-data storage bootstrap/cache /data /config
USER www-data
ENV SERVER_NAME=:8080
VOLUME /data
EXPOSE 8080
HEALTHCHECK --start-period=90s CMD curl -fsS -o /dev/null http://127.0.0.1:8080/up || exit 1
ENTRYPOINT ["docker/entrypoint.sh"]
CMD ["frankenphp", "run", "--config", "docker/Caddyfile"]
