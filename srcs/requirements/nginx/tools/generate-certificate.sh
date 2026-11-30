#!/bin/sh

set -eu

CERT=/etc/nginx/ssl/nginx.crt
KEY=/etc/nginx/ssl/nginx.key

if [ ! -f "$CERT" ]; then
    openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
    -keyout "$KEY" -out "$CERT" \
    -subj "/CN=${DOMAIN}"

    chmod 600 "$KEY"
fi

exec nginx -g 'daemon off;'
