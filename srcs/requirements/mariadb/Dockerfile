# "FROM" comando di Dockerfile per impostare l'immagine da usare per i comandi a venire
# FROM distribuzione:versione per scaricare quell'immagine del sistema operativo da utilizzare per il servizio
FROM alpine:3.23

# "RUN" comando di Dockerfile per eseguire comandi shell 
# "&&" perche' se fallisce, deve prevenire l'esecuzione di tutto il resto
RUN apk add --no-cache mariadb mariadb-client

# "mkdir -p" crea tutti i parenti della directory se necessario
RUN mkdir -p /run/mysqld/ /var/log/mysql/
# "chown -R" per dare ricorsivamente alle utenze specificate il possesso delle cartelle
# "mysql:mysql" --> user:group
RUN chown -R mysql:mysql /run/mysqld/ /var/log/mysql/
# "COPY" comando di Dockerfile per copiare src in dest
# copiando la configurazione di mariadb dentro il contaniner - CAMBIARE bind address perche' 127 nativo non va bene (i docker hanno bisogno di comunicare tra di loro)
COPY ./conf/mariadb-server.cnf /etc/my.cnf.d/mariadb-server.cnf
# copiando i comandi di inizializzazione di mariadb dentro il container, e dando permessi di esecuzione
COPY ./tools/init-db.sh /usr/local/bin/init-db.sh
RUN chmod 755 /usr/local/bin/init-db.sh

# serve per documentazione, non pubblica davvero la porta 
EXPOSE 3306

# decide l'entrypoint per l'inizializzazione del container
ENTRYPOINT [ "/usr/local/bin/init-db.sh" ]
