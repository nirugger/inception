#!/bin/sh

set -eu # (possibile -o pipefail: the return value of a pipeline is the status of the last command to exit with a non-zero status, or zero if no command exited with a non-zero status)

RED="\033[31m"
GREEN="\033[32m"
YELLOW="\033[33m"
RESET="\033[0m"

for secret in /run/secrets/wp_admin_pwd /run/secrets/wp_user_pwd /run/secrets/mdb_pwd; do
    if [ ! -f "$secret" ]; then
        echo -e "${RED}[ERROR]:${RESET} metti quelle password!"
        exit 1
    fi
done

WP_ADMIN_PWD="$(cat /run/secrets/wp_admin_pwd)" #CONTROLLARE CHE LA PASS CONSENTA SOLO ALPHANUMERI + ALCUNI CARATTERI SPECIALI!!!!
WP_USER_PWD="$(cat /run/secrets/wp_user_pwd)"
MDB_PWD="$(cat /run/secrets/mdb_pwd)"

#TRIES=0
#while ! nc -zv mariadb 3306; do
#    echo "Waiting for MariaDB to listen on port 3306..."
#    echo "trying to connect --> ATTEMPT ${TRIES}/30"
#    TRIES=$((TRIES + 1))
#    sleep 2
#    if [ "$TRIES" -ge 30 ]; then
#        printf "${RED}[ERROR]:${RESET} too many tries: aborting\n"
#        exit 1
#    fi
#done

if [ ! -f /var/www/html/wp-config.php ]; then
    cd /var/www/html

    echo "sto facendo php -d memory_limit=512M... e anche sto facendo wp core download..."
    php -d memory_limit=512M /usr/local/bin/wp core download --allow-root 

    echo "sto facendo wp config create..."
    wp config create --allow-root --dbname="${MYSQL_MDB}" --dbuser="${MYSQL_USER}" --dbpass="${MDB_PWD}" --dbhost="mariadb:3306"

    echo "sto facendo wp core install..."
    wp core install --allow-root --url="https://${DOMAIN}" --title="${WP_TITLE}" --admin_user="${WP_ADMIN}" --admin_password="${WP_ADMIN_PWD}" --admin_email="${WP_ADMIN_EMAIL}" --skip-email

    echo "sto facendo wp user create..."
    wp user create --allow-root "${WP_USER}" "${WP_USER_EMAIL}" --user_pass="${WP_USER_PWD}" --role=author

else
    echo -e "${GREEN}[OK]:${RESET} skipping init"

fi

chown -R nobody:nobody /var/www/html

exec php-fpm84 --nodaemonize
