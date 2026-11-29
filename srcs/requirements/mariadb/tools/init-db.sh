#!/bin/sh
# "set" modifica le opzioni della shell
# "-e" termina tutto al primo exit status != 0
# "-u" fa fallire lo script quando si usa una variabile non definita
set -e -u

RED="\033[31m"
GREEN="\033[32m"
YELLOW="\033[33m"
RESET="\033[0m"

if [ ! -d "/var/lib/mysql/mysql" ]; then
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql/
fi


if [ ! -d "/var/lib/mysql/${MYSQL_MDB}" ]; then

    for secret in /run/secrets/mdb_pwd /run/secrets/mdbr_pwd; do
        if [ ! -f "$secret" ]; then
            echo -e "${RED}[ERROR]:${RESET} metti quelle password!"
            exit 1
        fi
    done

    MDB_PWD="$(cat /run/secrets/mdb_pwd)"  #CONTROLLARE CHE LA PASS CONTENGA SOLO ALPHANUMERI + ALCUNI CARATTERI SPECIALI!!!!
    MDBR_PWD="$(cat /run/secrets/mdbr_pwd)"

#   "--bootstrap" apre mariadb senza rete o client (FLUSH PRIVILEGES serve per ricaricare le tabelle dei permessi)
    mariadbd --user=mysql --bootstrap << EOSQL
    FLUSH PRIVILEGES;
    DROP DATABASE IF EXISTS test;
    CREATE USER IF NOT EXISTS \`${MYSQL_USER}\`@'%' IDENTIFIED BY '${MDB_PWD}';
    ALTER USER 'root'@'localhost' IDENTIFIED BY '${MDBR_PWD}';
    GRANT ALL ON \`${MYSQL_MDB}\`.* TO \`${MYSQL_USER}\`@'%';
    CREATE DATABASE IF NOT EXISTS \`${MYSQL_MDB}\`;
    FLUSH PRIVILEGES;
EOSQL
fi

# "exec" sostituisce il programma in esecuzione nello stesso processo, mantenendo il PID
exec mariadbd --user=mysql --datadir=/var/lib/mysql/
