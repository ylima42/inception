# USER_DOC.md — User & Administrator Documentation

> This document explains how to start, use, and manage the **Inception** stack as an end user or system administrator.

---

## Table of Contents

1. [What Services Are Provided](#1-what-services-are-provided)
2. [Starting and Stopping the Project](#2-starting-and-stopping-the-project)
3. [Accessing the Website and Admin Panel](#3-accessing-the-website-and-admin-panel)
4. [Locating and Managing Credentials](#4-locating-and-managing-credentials)
5. [Checking That Services Are Running Correctly](#5-checking-that-services-are-running-correctly)

---

## 1. What Services Are Provided

The Inception stack runs three services, each in its own Docker container:

| Container | Service | Description |
|-----------|---------|-------------|
| `nginx` | Nginx | HTTPS reverse proxy. The only entry point from the outside world. Listens on port **443** (TLSv1.2 / TLSv1.3). |
| `wordpress` | WordPress + PHP-FPM | The web application. Serves the WordPress site via PHP-FPM 8.2 on internal port 9000. |
| `mariadb` | MariaDB | The relational database. Stores all WordPress content. Only accessible internally on port 3306. |

All services communicate over a private Docker bridge network named `inception`. Only port **443** is exposed to the host machine.

---

## 2. Starting and Stopping the Project

All operations are managed via the `Makefile` located in `inception/inception/`.

```bash
cd inception/inception
```

### Start the stack

```bash
make
```

This will:
- Create the data directories on the host (`/home/ylima/data/db` and `/home/ylima/data/wordpress`)
- Add `ylima.42.fr → 127.0.0.1` to `/etc/hosts` (requires `sudo`)
- Build all Docker images (first run takes a few minutes)
- Start all containers in background (detached) mode

### Stop the stack (keep data)

```bash
make down
```

Stops and removes the containers. **Volumes and data are preserved.** Run `make` again to restart.

### Full restart

```bash
make re
```

Equivalent to `make down && make all`.

### Stop and remove everything (images + volumes)

```bash
make clean
```

Removes containers, images **and** volumes. The data on the host filesystem at `/home/ylima/data/` is **not** deleted.

### Remove everything including host data

```bash
make fclean
```

Does everything `clean` does **plus** permanently deletes `/home/ylima/data/`. Use with caution.

---

## 3. Accessing the Website and Admin Panel

### Website

Once the stack is running, open your browser and go to:

```
https://ylima.42.fr
```

> **Security warning**: The TLS certificate is self-signed. Your browser will display a warning ("Your connection is not private" or similar). Click **Advanced → Proceed** to accept and continue. This is expected and normal for a 42 school project.

### WordPress Admin Panel

```
https://ylima.42.fr/wp-admin
```

Log in with the admin credentials (see section 4 below).

---

## 4. Locating and Managing Credentials

All sensitive credentials are stored as **Docker secrets** (plain text files) in:

```
inception/inception/secrets/
```

| File | Contains |
|------|---------|
| `secrets/db_password.txt` | Password for the MariaDB application user (`wpuser`) |
| `secrets/db_root_password.txt` | Password for the MariaDB `root` account |
| `secrets/credentials.txt` | WordPress admin credentials in the format `username:password` |

> **Important**: These files are excluded from version control (`.gitignore`). Do **not** commit them to Git.

### WordPress Users

| Role | Username | Email |
|------|---------|-------|
| Administrator | `ylima` | `ylima@42.fr` |
| Editor | `ylima_user` | `ylima_user@42.fr` |

The admin password is read from `secrets/credentials.txt`. The editor account uses a fixed password defined in the setup script (`user_password_42` — change it if needed).

### Changing Credentials

1. Edit the relevant file in `secrets/`.
2. Run `make re` to rebuild and restart the containers (or `make fclean` followed by `make` for a full clean reset).

---

## 5. Checking That Services Are Running Correctly

### Check container status

```bash
docker ps
```

All three containers (`nginx`, `wordpress`, `mariadb`) should show status **Up**.

### Follow live logs

```bash
make logs
```

Or for a specific service:

```bash
docker logs -f nginx
docker logs -f wordpress
docker logs -f mariadb
```

### Quick health checks

**Nginx (HTTPS):**
```bash
curl -k https://ylima.42.fr
```
Should return HTML content from WordPress.

**MariaDB:**
```bash
make shell-db
# or directly:
docker exec -it mariadb mariadb -u root -p
```
Enter the root password from `secrets/db_root_password.txt`.

**WordPress (PHP-FPM):**
```bash
make shell-wp
# Inside:
php-fpm8.2 -t   # test configuration
```

### Verify data persistence

Data is stored persistently at:

| Path | Contents |
|------|---------|
| `/home/ylima/data/db/` | MariaDB database files |
| `/home/ylima/data/wordpress/` | WordPress files (`wp-config.php`, plugins, uploads, etc.) |

These directories survive container stops and restarts. Only `make fclean` removes them.
