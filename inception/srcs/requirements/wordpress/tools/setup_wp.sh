#!/bin/bash
DB_PASS=$(cat $MYSQL_PASSWORD_FILE)

cd /var/www/html

# Instala o WordPress só se não existir
if [ ! -f "wp-config.php" ]; then
    wp core download --allow-root
    wp config create \
        --dbname=$MYSQL_DATABASE \
        --dbuser=$MYSQL_USER \
        --dbpass=$DB_PASS \
        --dbhost=mariadb:3306 \
        --allow-root
    wp core install \
        --url=https://$DOMAIN_NAME \
        --title="Inception" \
        --admin_user=$WP_ADMIN_USER \
        --admin_password=$(cat /run/secrets/credentials.txt | cut -d: -f2) \
        --admin_email=$WP_ADMIN_EMAIL \
        --skip-email \
        --allow-root
    # Criar segundo usuário
    wp user create $WP_USER $WP_USER_EMAIL \
        --role=editor \
        --user_pass="user_password_42" \
        --allow-root
fi

exec php-fpm7.4 -F
