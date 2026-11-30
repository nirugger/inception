# User documentation

## What the stack provides

| Service     | Role                                                        | Reachable from        |
|-------------|-------------------------------------------------------------|-----------------------|
| `nginx`     | HTTPS web server (TLSv1.2/1.3), the only entry point        | the VM, port **443**  |
| `wordpress` | WordPress website, PHP executed by php-fpm                  | `nginx` only (9000)   |
| `mariadb`   | Database storing posts, users and settings                  | `wordpress` only (3306) |

The website is available at **https://nirugger.42.fr**.

## Start and stop

Run these commands from the root of the repository:

| Command       | Effect                                                                     |
|---------------|----------------------------------------------------------------------------|
| `make`        | Build the images (if needed) and start all services in the background      |
| `make down`   | Stop and remove the containers. The website data is kept                   |
| `make fclean` | Remove containers, images, volumes **and all website data** (asks for sudo)|
| `make re`     | Full reset: `fclean` then `make`                                           |

## Access the website and the administration panel

1. Make sure `/etc/hosts` contains `127.0.0.1 nirugger.42.fr`.
2. Open **https://nirugger.42.fr**. The browser shows a security warning because the
   certificate is self-signed: the connection is encrypted, but no trusted authority vouches
   for it. Accept the warning to continue.
3. The administration panel is at **https://nirugger.42.fr/wp-admin**.
   - Administrator: user name set by `WP_ADMIN` in `srcs/.env`
   - Second user (role *author*): user name set by `WP_USER` in `srcs/.env`

Plain `http://` (port 80) is not served.

## Credentials

| What                       | Where                         |
|----------------------------|-------------------------------|
| WordPress admin password   | `secrets/wp_admin_pwd`        |
| WordPress user password    | `secrets/wp_user_pwd`         |
| MariaDB user password      | `secrets/mdb_pwd`             |
| MariaDB root password      | `secrets/mdbr_pwd`            |
| User names, e-mails, domain| `srcs/.env`                   |

These files are never committed to git. Passwords are only applied on the **first**
installation: to change them, edit the files and run `make re` (this erases the website data),
or change them from the WordPress admin panel.

## Check that the services are running

```sh
docker ps                                    # 3 containers "Up"; mariadb shows "(healthy)"
                                             # only nginx publishes 0.0.0.0:443->443/tcp
docker logs nginx                            # access and error log of the web server
docker logs wordpress                        # installation steps and php-fpm messages
docker logs mariadb                          # "ready for connections"
curl -kI https://nirugger.42.fr              # expected: HTTP/1.1 200 OK
```

Quick troubleshooting:
- **502 Bad Gateway**: nginx works but cannot reach php-fpm → check `docker logs wordpress`.
- **"Error establishing a database connection"**: WordPress cannot reach MariaDB → check
  `docker logs mariadb` and that the password files have not changed since installation.
- **Browser cannot connect at all**: check that the `nginx` container is up and that
  `/etc/hosts` contains the domain.
