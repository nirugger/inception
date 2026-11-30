# Developer documentation

## Set up the environment from scratch

### Prerequisites

- A Linux virtual machine (developed on Fedora in VirtualBox)
- Docker Engine and the Docker Compose plugin (`docker compose version` must work).
  On Fedora install Docker CE from the official Docker repository, then:
  ```sh
  sudo systemctl enable --now docker
  sudo usermod -aG docker $USER      # log out and back in
  ```
- `make`, `git`, `sudo` rights

### Domain name

```sh
echo "127.0.0.1 nirugger.42.fr" | sudo tee -a /etc/hosts
```
Only add the line: `localhost` and the other entries must stay in the file.

### Data directories

The named volumes store their data in `/home/nirugger/data`. The Makefile creates the
sub-directories, but on a system with SELinux enforcing (Fedora) the parent directory must be
labelled once so that containers may access it:

```sh
mkdir -p /home/nirugger/data
sudo chcon -Rt container_file_t /home/nirugger/data
ls -Z /home/nirugger/data          # should show container_file_t
```
`make fclean` deletes the content of `data/` but not the directory itself, so the label is kept
and inherited by the directories created later.

### Configuration file: `srcs/.env`

Copy `srcs/.env.example` to `srcs/.env` and fill in the values:

```sh
DOMAIN=nirugger.42.fr

# MariaDB
MYSQL_MDB=wordpress          # database name
MYSQL_USER=wpuser            # database user used by WordPress

# WordPress
WP_TITLE=Inception
WP_ADMIN=...                 # must NOT contain "admin" / "Admin" / "administrator"
WP_ADMIN_EMAIL=...
WP_USER=...
WP_USER_EMAIL=...
```

### Secrets: `secrets/`

One password per file, without a trailing newline, using letters, digits and simple symbols
(no quotes):

```sh
mkdir -p secrets
printf '%s' 'choose-a-password' > secrets/mdbr_pwd      # MariaDB root
printf '%s' 'choose-a-password' > secrets/mdb_pwd       # MariaDB user for WordPress
printf '%s' 'choose-a-password' > secrets/wp_admin_pwd  # WordPress administrator
printf '%s' 'choose-a-password' > secrets/wp_user_pwd   # WordPress second user
```

`secrets/*` and `srcs/.env` are listed in `.gitignore`. Docker Compose mounts each secret as
a read-only file in `/run/secrets/<name>`, only in the services that declare it.

## Build and launch

```sh
make        # mkdir -p data dirs + docker compose -f srcs/docker-compose.yml up --build -d
make down   # docker compose down
make fclean # docker compose down --rmi all -v + sudo rm -rf /home/nirugger/data/*
make re     # fclean + make
```

What happens on the first start:
1. **mariadb** (`tools/init-db.sh`): if the data directory is empty, runs
   `mariadb-install-db`, then creates the database and the WordPress user with
   `mariadbd --bootstrap` (no network during setup), then `exec mariadbd`.
2. **wordpress** (`tools/wp-init.sh`): waits for MariaDB, then with `wp-cli` downloads
   WordPress, creates `wp-config.php`, installs the site and creates the second user;
   finally `chown`s the files to `nobody` and `exec php-fpm84 --nodaemonize`.
3. **nginx** (`tools/generate-certificate.sh`): generates a self-signed certificate with
   `openssl` if it does not exist, then `exec nginx -g 'daemon off;'`.

On the following starts every initialisation step is skipped.

## Manage containers and volumes

```sh
docker compose -f srcs/docker-compose.yml ps        # state of the services
docker compose -f srcs/docker-compose.yml logs -f   # follow all logs
docker compose -f srcs/docker-compose.yml stop      # stop, keep containers
docker compose -f srcs/docker-compose.yml start     # restart stopped containers
docker exec -it mariadb sh                          # shell inside a container
docker exec -it mariadb mariadb -u root -p          # MariaDB client (root password from secrets/mdbr_pwd)
docker exec wordpress wp user list --allow-root --path=/var/www/html
docker network inspect mynetwork                    # containers and their IPs
docker volume ls                                    # mdb_vol, wp_vol
docker volume inspect wp_vol                        # shows device /home/nirugger/data/wordpress
```

Checking that a configuration is really loaded:
- MariaDB: `docker exec mariadb my_print_defaults mysqld`
- php-fpm: `docker exec wordpress php-fpm84 -tt`
- nginx: `docker exec nginx nginx -T`

## Where the data is stored and how it persists

| Volume    | Mounted in                                          | Host directory                  | Content                     |
|-----------|-----------------------------------------------------|---------------------------------|-----------------------------|
| `mdb_vol` | `mariadb:/var/lib/mysql`                            | `/home/nirugger/data/mariadb`   | database files              |
| `wp_vol`  | `wordpress:/var/www/html`, `nginx:/var/www/html`    | `/home/nirugger/data/wordpress` | WordPress code and uploads  |

- `make down` / `docker compose down` removes the containers but **not** the volumes: the
  website comes back unchanged with `make`.
- `docker compose down -v` removes the Docker volume objects, but because they are backed by
  host directories the files stay on disk; `make fclean` deletes them explicitly.
- The same `wp_vol` is mounted at the same path in `nginx` and `wordpress`: nginx serves the
  static files directly and sends php-fpm the path `/var/www/html/<script>.php`, which must
  exist at the same location in the `wordpress` container.
- The TLS certificate is not in a volume: it lives in the nginx container and is regenerated
  whenever the container is recreated (`down` + `up`), not on a simple restart.
