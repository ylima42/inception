# DEV_DOC.md — Developer Documentation

> This document describes how a developer can set up the environment from scratch, build and run the project, manage containers and volumes, and understand where data lives.

---

## Table of Contents

1. [Repository Structure](#1-repository-structure)
2. [Prerequisites](#2-prerequisites)
3. [Setting Up the Environment](#3-setting-up-the-environment)
4. [Building and Launching the Project](#4-building-and-launching-the-project)
5. [Useful Container Management Commands](#5-useful-container-management-commands)
6. [Data Storage and Persistence](#6-data-storage-and-persistence)
7. [How Each Service Works](#7-how-each-service-works)

---

## 1. Repository Structure

```
inception/
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
└── inception/                        ← project root (run make from here)
    ├── Makefile
    ├── secrets/                      ← Docker secret files (NOT committed to Git)
    │   ├── db_password.txt
    │   ├── db_root_password.txt
    │   └── credentials.txt
    └── srcs/
        ├── .env                      ← Non-sensitive environment variables
        ├── docker-compose.yml
        └── requirements/
            ├── nginx/
            │   ├── Dockerfile
            │   └── conf/
            │       └── nginx.conf
            ├── mariadb/
            │   ├── Dockerfile
            │   ├── conf/
            │   │   └── 50-server.cnf
            │   └── tools/
            │       └── init_db.sh
            └── wordpress/
                ├── Dockerfile
                ├── conf/
                │   └── www.conf
                └── tools/
                    └── setup_wp.sh
```

---

## 2. Prerequisites

### Software Requirements

| Tool | Minimum Version | Notes |
|------|----------------|-------|
| Docker Engine | 24.x | Install via official Docker repository |
| Docker Compose (v2) | 2.x | Included with Docker Desktop; on Linux install the plugin |
| GNU Make | any | Usually pre-installed on Linux |
| `sudo` | — | Required to modify `/etc/hosts` and create `/home/ylima/data/` |

### Installing Docker on Debian/Ubuntu

```bash
# Remove old versions
sudo apt-get remove docker docker-engine docker.io containerd runc

# Install via convenience script (dev environments only)
curl -fsSL https://get.docker.com | sh

# Add your user to the docker group (re-login after this)
sudo usermod -aG docker $USER
```

### Verify installation

```bash
docker --version          # e.g. Docker version 24.0.7
docker compose version    # e.g. Docker Compose version v2.23.0
make --version
```

---

## 3. Setting Up the Environment

### Step 1 — Clone the repository

```bash
git clone <repo-url>
cd inception/inception
```

### Step 2 — Review `srcs/.env`

This file contains **non-sensitive** configuration that is passed to containers via `env_file:`:

```ini
DOMAIN_NAME=ylima.42.fr

MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser
MYSQL_PASSWORD_FILE=/run/secrets/db_password
MYSQL_ROOT_PASSWORD_FILE=/run/secrets/db_root_password

WP_ADMIN_USER=ylima
WP_ADMIN_EMAIL=ylima@42.fr
WP_USER=ylima_user
WP_USER_EMAIL=ylima_user@42.fr
```

Change `DOMAIN_NAME`, user names, and emails as needed for your login.

### Step 3 — Create the secret files

The `secrets/` directory must contain exactly three files:

```bash
# MariaDB application user password
echo "your_db_password" > secrets/db_password.txt

# MariaDB root password
echo "your_root_password" > secrets/db_root_password.txt

# WordPress admin credentials (format: username:password)
echo "ylima:your_admin_password" > secrets/credentials.txt
```

> **Security note**: These files are listed in `.gitignore` and must never be committed. They are mounted as Docker secrets at `/run/secrets/<name>` inside the containers that need them.

### Step 4 — (Optional) Add host entry manually

The Makefile adds this automatically, but if you prefer to do it yourself:

```bash
echo "127.0.0.1 ylima.42.fr" | sudo tee -a /etc/hosts
```

---

## 4. Building and Launching the Project

### All-in-one command

```bash
make
```

Internally this runs:

```bash
mkdir -p /home/ylima/data/db /home/ylima/data/wordpress
grep -q "ylima.42.fr" /etc/hosts || echo "127.0.0.1 ylima.42.fr" | sudo tee -a /etc/hosts
docker compose -f srcs/docker-compose.yml up --build -d
```

### Makefile targets reference

| Target | Command | Description |
|--------|---------|-------------|
| `all` (default) | `make` | Create dirs, patch `/etc/hosts`, build & start |
| `down` | `make down` | Stop & remove containers; keep volumes & images |
| `re` | `make re` | `down` + `all` |
| `clean` | `make clean` | Remove containers, all images, and volumes |
| `fclean` | `make fclean` | `clean` + `rm -rf /home/ylima/data` |
| `logs` | `make logs` | Tail logs from all containers (`-f`) |
| `shell-db` | `make shell-db` | Interactive MariaDB shell as root |
| `shell-wp` | `make shell-wp` | Bash shell inside the WordPress container |

### Rebuild a single service

```bash
docker compose -f srcs/docker-compose.yml build wordpress
docker compose -f srcs/docker-compose.yml up -d wordpress
```

---

## 5. Useful Container Management Commands

### Inspect running containers

```bash
docker ps                               # all running containers
docker stats                            # live CPU/memory usage
docker inspect mariadb                  # full container metadata (JSON)
```

### Logs

```bash
docker logs mariadb                     # full log output
docker logs -f nginx                    # follow live
docker logs --tail 50 wordpress         # last 50 lines
```

### Execute commands inside containers

```bash
# WordPress — general shell
docker exec -it wordpress bash

# MariaDB — database shell
docker exec -it mariadb mariadb -u root -p
# (enter root password from secrets/db_root_password.txt)

# Nginx — check config syntax
docker exec -it nginx nginx -t

# Check PHP-FPM status inside WordPress
docker exec -it wordpress php-fpm8.2 -t
```

### Network inspection

```bash
docker network ls                            # list networks
docker network inspect inception_inception   # show containers on this network
```

### Volume inspection

```bash
docker volume ls                             # list volumes
docker volume inspect inception_db           # show mount details
docker volume inspect inception_wordpress
```

### Stopping and cleaning

```bash
# Stop all containers without removing them
docker compose -f srcs/docker-compose.yml stop

# Remove stopped containers
docker compose -f srcs/docker-compose.yml rm

# Remove everything (containers, networks, volumes)
docker compose -f srcs/docker-compose.yml down --volumes --rmi all
```

---

## 6. Data Storage and Persistence

### Volume configuration

The project uses **named Docker volumes backed by bind mounts**:

```yaml
volumes:
  db:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/ylima/data/db

  wordpress:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/ylima/data/wordpress
```

This means Docker manages the volumes internally (they appear in `docker volume ls`) but the data is physically stored at predictable host paths.

### Host data paths

| Host Path | Docker Volume | Container Path | Contents |
|-----------|--------------|----------------|---------|
| `/home/ylima/data/db/` | `inception_db` | `/var/lib/mysql` (MariaDB) | Database files |
| `/home/ylima/data/wordpress/` | `inception_wordpress` | `/var/www/html` (WordPress + Nginx) | WordPress core, themes, plugins, uploads |

### Persistence behaviour

| Action | Data survives? |
|--------|---------------|
| `make down` | ✅ Yes |
| `make re` | ✅ Yes |
| `make clean` | ✅ Yes (host dirs remain) |
| `make fclean` | ❌ No (host dirs are deleted) |
| Container crash / restart | ✅ Yes (`restart: unless-stopped`) |

### Backup

To back up all project data:

```bash
# Stop containers first (optional, for consistency)
make down

# Archive host data
tar -czf inception_backup_$(date +%Y%m%d).tar.gz /home/ylima/data/

# Restart
make
```

---

## 7. How Each Service Works

### Nginx

- **Base image**: `debian:12`
- **Exposed port**: `443` (host) → `443` (container). Port 80 is intentionally not used.
- **TLS**: A self-signed RSA-2048 certificate is generated at **build time** via `openssl req -x509`. The key and certificate are stored inside the image at `/etc/ssl/private/nginx.key` and `/etc/ssl/certs/nginx.crt`.
- **Role**: Acts as a reverse proxy. All HTTPS traffic is terminated here and forwarded to WordPress via FastCGI (`fastcgi_pass wordpress:9000`).
- **Key file**: `srcs/requirements/nginx/conf/nginx.conf`

### WordPress

- **Base image**: `debian:12`
- **PHP**: PHP-FPM 8.2 with `php8.2-mysql`, `php8.2-curl`, `php8.2-gd`
- **WP-CLI**: Downloaded at build time from the official GitHub release for automated setup.
- **Entrypoint**: `tools/setup_wp.sh`
  - Reads the DB password from `/run/secrets/db_password`
  - Downloads WordPress core, generates `wp-config.php`, waits for MariaDB to be ready, installs the site, and creates a second (editor) user.
  - Idempotent: if `wp-config.php` already exists (i.e. data persists), setup is skipped.
- **Process**: Launches `php-fpm8.2 -F` (foreground) as the container's main process.
- **Key files**: `srcs/requirements/wordpress/conf/www.conf`, `srcs/requirements/wordpress/tools/setup_wp.sh`

### MariaDB

- **Base image**: `debian:12`
- **Entrypoint**: `tools/init_db.sh`
  - Reads passwords from `/run/secrets/db_password` and `/run/secrets/db_root_password`
  - Initialises the data directory, creates the application database and user, sets the root password, and starts `mysqld_safe`.
- **Configuration**: `conf/50-server.cnf` overrides the default MariaDB config (sets `bind-address = 0.0.0.0` so WordPress can connect over the Docker network).
- **Port**: `3306` — only reachable from within the `inception` Docker network.

### Docker secrets

Secrets are declared in `docker-compose.yml` and injected as read-only files:

```yaml
secrets:
  db_password:
    file: ../secrets/db_password.txt
  db_root_password:
    file: ../secrets/db_root_password.txt
  credentials:
    file: ../secrets/credentials.txt
```

Inside each container that declares a secret, the file is available at `/run/secrets/<secret-name>`. Scripts read it with `$(cat /run/secrets/db_password)`. This keeps credentials out of the container environment and out of `docker inspect` output.
