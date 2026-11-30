*This project has been created as part of the 42 curriculum by nirugger.*

# Inception

## Description

Inception is a system administration project: it sets up a small web infrastructure made of
three services, each running in its own Docker container, orchestrated with Docker Compose
inside a virtual machine.

The stack serves a WordPress website at `https://nirugger.42.fr`:

```
browser ──HTTPS :443──▶ nginx ──FastCGI :9000──▶ wordpress (php-fpm) ──TCP :3306──▶ mariadb
                          │                            │                               │
                          └──────── wp_vol ────────────┘                            mdb_vol
                                (/var/www/html)                                 (/var/lib/mysql)
```

- **nginx**: the only entry point of the infrastructure. It listens on port 443 only,
  accepts TLSv1.2 and TLSv1.3 only, serves static files and forwards `.php` requests to php-fpm.
- **wordpress**: WordPress + php-fpm 8.4 (no web server). Installed and configured
  automatically with `wp-cli` on first start.
- **mariadb**: MariaDB 11.4 database (no web server). Database and users are created on first start.

### Project description

#### Use of Docker and sources

Every image is built from my own Dockerfile, starting from `alpine:3.23` (the penultimate
stable Alpine release at the time of writing). No ready-made image is pulled apart from the
Alpine base.

```
Makefile                      # builds and runs everything through docker compose
secrets/                      # passwords (git-ignored), mounted as Docker secrets
srcs/
├── .env                      # non-sensitive configuration (git-ignored)
├── docker-compose.yml
└── requirements/
    ├── mariadb/   Dockerfile, conf/mariadb-server.cnf, tools/init-db.sh
    ├── wordpress/ Dockerfile, conf/www.conf,           tools/wp-init.sh
    └── nginx/     Dockerfile, conf/nginx.conf,         tools/generate-certificate.sh
```

#### Main design choices

- **One process per container, running as PID 1.** Each entrypoint script performs the
  one-time initialisation and then uses `exec` to replace itself with the daemon running in
  the foreground (`mariadbd`, `php-fpm84 --nodaemonize`, `nginx -g 'daemon off;'`). The daemon
  therefore receives the signals sent by `docker stop` and shuts down cleanly. No
  `tail -f`, `sleep infinity` or infinite loops are used.
- **Idempotent initialisation.** The scripts check whether the work was already done (database
  directory, `wp-config.php`, certificate) so that restarts never reinstall anything.
- **Startup order.** `mariadb` has a healthcheck (`mariadb-admin ping`) and `wordpress` waits
  for it with `depends_on: condition: service_healthy`. `nginx` depends on `wordpress`.
- **TLS certificate generated at container start**, only if missing: the private key is
  never stored in an image layer.
- **Logs go to stdout/stderr**, so that `docker logs <service>` shows them.
- **Restart policy** `unless-stopped`: containers restart after a crash.

#### Virtual Machines vs Docker

A virtual machine emulates hardware through a hypervisor and runs a complete operating
system with its own kernel: it is strongly isolated but heavy (GBs, slow boot). A Docker
container is an ordinary process of the host that **shares the host kernel** and is isolated
by **namespaces** (what it can see: PIDs, network, filesystem…) and **cgroups** (how many
resources it can use). Containers are lightweight (MBs, start in milliseconds) and
reproducible, but less isolated than a VM. In this project both are used: the VM is the host,
the services run as containers inside it.

#### Secrets vs Environment Variables

Environment variables are convenient for configuration (domain name, database name, user
names) but are visible to anyone who can run `docker inspect` and are inherited by every
child process. Docker secrets are mounted as files in `/run/secrets/` only in the containers
that declare them and never appear in the image or in `docker inspect`. Here, non-sensitive
values live in `srcs/.env` and every password lives in `secrets/`; both are ignored by git.

#### Docker Network vs Host Network

With `network: host` a container uses the host network stack directly: no isolation, and any
port it opens is open on the host. A user-defined **bridge** network (`mynetwork`) gives each
container its own IP on a private virtual network and an embedded DNS that resolves service
names (`mariadb`, `wordpress`). Only the ports explicitly published (`443` on nginx) are
reachable from outside; MariaDB and php-fpm are reachable only by the other containers.

#### Docker Volumes vs Bind Mounts

A bind mount maps an arbitrary host path into a container; it is managed by the user, not by
Docker. A **named volume** is a resource managed by Docker (`docker volume ls`,
`docker volume inspect`) and referenced by name in the services. This project uses two named
volumes, `mdb_vol` and `wp_vol`, created with the `local` driver and `driver_opts` so that
their data is stored in `/home/nirugger/data/` on the host, as required by the subject.

## Instructions

Prerequisites: a Linux VM with Docker Engine and the Docker Compose plugin, `make`, and
`sudo` rights.

1. Add the domain to the VM: append `127.0.0.1 nirugger.42.fr` to `/etc/hosts`.
2. Create `srcs/.env` and the four files in `secrets/` (see [DEV_DOC.md](DEV_DOC.md)).
3. Run:

```sh
make        # build the images and start the stack
make down   # stop and remove the containers
make clean  # same as down
make fclean # also remove images, volumes and all data in /home/nirugger/data
make re     # fclean + make
```

4. Open `https://nirugger.42.fr` and accept the self-signed certificate warning.

See [USER_DOC.md](USER_DOC.md) for day-to-day usage and [DEV_DOC.md](DEV_DOC.md) for setup details.

## Resources

- Docker documentation: Dockerfile reference, Compose file reference, secrets, volumes, networking — https://docs.docker.com
- Docker best practices for writing Dockerfiles — https://docs.docker.com/build/building/best-practices/
- MariaDB documentation: `mariadb-install-db`, server options, `mariadb-admin` — https://mariadb.com/kb
- PHP-FPM configuration — https://www.php.net/manual/en/install.fpm.configuration.php
- WP-CLI commands — https://developer.wordpress.org/cli/commands/
- NGINX documentation: `ngx_http_ssl_module`, `ngx_http_fastcgi_module` — https://nginx.org/en/docs/
- Alpine Linux releases — https://alpinelinux.org/releases/
- RFC 8996 (deprecation of TLS 1.0 and 1.1)

### Use of AI

I used an AI assistant (Claude) as a tutor while resuming the project after a break:

- **Concept review**: VM vs containers, PID 1 and `exec`, FastCGI/php-fpm, TLS and
  self-signed certificates, Docker networks, volumes and secrets.
- **Code review and debugging**: it reviewed my Dockerfiles, scripts, `docker-compose.yml` and
  Makefile and pointed out bugs (a broken retry loop in `wp-init.sh`, a missing `[mysqld]`
  group in the MariaDB config, the wrong php-fpm pool directory causing a 502, the `$$` escaping
  in the Makefile), which I then fixed myself.
- **Documentation**: it drafted these Markdown files from the decisions taken in the project;
  I reviewed and adapted them.

All code was written by me, and I can explain every line of it.
