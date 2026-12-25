FROM php:8.3-fpm-bookworm AS runtime
RUN apt-get update && apt-get install -y nginx supervisor git unzip libicu-dev libzip-dev libpng-dev libjpeg-dev libfreetype6-dev \
 && docker-php-ext-configure gd --with-freetype --with-jpeg \
 && docker-php-ext-install bcmath intl opcache pdo_mysql sockets zip gd \
 && pecl install redis && docker-php-ext-enable redis \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /var/www/html
COPY . /var/www/html
COPY app/bin/configure-magento.sh /usr/local/bin/configure-magento
EXPOSE 8080
CMD ["php-fpm","-F"]
