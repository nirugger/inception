FROM alpine:3.23

RUN apk add --no-cache nginx openssl

COPY ./conf/nginx.conf /etc/nginx/http.d/default.conf

COPY ./tools/generate-certificate.sh /usr/local/bin/generate-certificate.sh

RUN chmod 755 /usr/local/bin/generate-certificate.sh

RUN mkdir -p /etc/nginx/ssl/

RUN ln -sf /dev/stdout /var/log/nginx/access.log && ln -sf /dev/stderr /var/log/nginx/error.log

EXPOSE 443

ENTRYPOINT [ "/usr/local/bin/generate-certificate.sh" ]

