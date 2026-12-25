FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --ignore-platform-req=ext-pdo_mysql
COPY . .
RUN composer dump-autoload --no-dev --optimize --no-scripts

FROM dunglas/frankenphp:1-php8.4
RUN docker-php-ext-install pdo_mysql \
    && mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
    # Počúva na porte 8080, práva na nízke porty netreba.
    && setcap -r /usr/local/bin/frankenphp
WORKDIR /app
COPY --from=vendor /app .
RUN php artisan package:discover && php artisan route:cache && php artisan view:cache \
    && chown -R www-data:www-data storage bootstrap/cache /data /config
USER www-data
ENV SERVER_NAME=:8080
VOLUME /data
EXPOSE 8080
HEALTHCHECK --start-period=90s CMD curl -fsS -o /dev/null http://127.0.0.1:8080/up || exit 1
ENTRYPOINT ["docker/entrypoint.sh"]
CMD ["frankenphp", "run", "--config", "/etc/frankenphp/Caddyfile"]
