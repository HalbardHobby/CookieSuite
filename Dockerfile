FROM dunglas/frankenphp:php8.3 AS base
WORKDIR /app
RUN install-php-extensions pdo_pgsql opcache

FROM base AS build
RUN install-php-extensions zip
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-interaction --prefer-dist --no-scripts --no-autoloader
COPY . .
RUN composer dump-autoload --no-dev --optimize

FROM base
ENV SERVER_NAME=:8080 LOG_CHANNEL=stderr
RUN cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"
COPY --from=build --chown=www-data:www-data /app /app
RUN chown -R www-data:www-data /data/caddy /config/caddy
USER www-data
EXPOSE 8080
HEALTHCHECK CMD curl -fsS http://localhost:8080/up || exit 1
CMD ["sh", "-c", "php artisan optimize && exec frankenphp run --config /etc/frankenphp/Caddyfile"]