FROM alpine:3.23

RUN apk add --no-cache \
    php84 php84-fpm php84-phar php84-mysqli php84-mbstring php84-xml php84-pdo_mysql curl netcat-openbsd

RUN curl -o /usr/local/bin/wp https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar && chmod 755 /usr/local/bin/wp

COPY ./conf/www.conf /etc/php84/php84-fpm.d/www.conf

RUN sed -i 's|^;*error_log = .*|error_log = /proc/self/fd/2|' /etc/php84/php-fpm.conf

COPY ./tools/wp-init.sh /usr/local/bin/wp-init.sh

RUN chmod 755 /usr/local/bin/wp-init.sh

RUN mkdir -p /var/www/html

# WORKDIR /var/www/html

EXPOSE 9000

ENTRYPOINT [ "/usr/local/bin/wp-init.sh" ]

