*This project has been created as part of the 42 curriculum by ylima.*

---

# Inception

## Description

**Inception** is a system administration and DevOps project from the 42 school curriculum. The goal is to set up a small, fully functional web infrastructure using **Docker** and **Docker Compose**, with each service running in its own dedicated container.

The stack consists of three services communicating over an isolated private Docker network:

| Service | Role | Base Image |
|---------|------|------------|
| **Nginx** | Reverse proxy / HTTPS entry point (TLSv1.2/1.3 only, port 443) | `debian:12` |
| **WordPress** | Application server running PHP-FPM 8.2 | `debian:12` |
| **MariaDB** | Relational database backend | `debian:12` |

All images are built from scratch using custom Dockerfiles based on Debian 12 (Bookworm) — no pre-built service images are used (e.g. no `wordpress:latest` or `mariadb:latest` from Docker Hub).

Data is persisted across container restarts via Docker volumes backed by bind mounts on the host machine (`/home/ylima/data/`).

Sensitive credentials (database passwords, WordPress admin password) are managed via **Docker secrets** mounted at `/run/secrets/` inside the containers, never exposed through environment variables.

---

### Design Choices

#### Virtual Machines vs Docker

| Virtual Machines | Docker Containers |
|-----------------|-------------------|
| Full OS per VM, heavy (GBs of disk, seconds to start) | Shares host kernel, lightweight (MBs, milliseconds to start) |
| Strong hardware-level isolation | Process-level isolation via namespaces and cgroups |
| Ideal for heterogeneous OS environments | Ideal for reproducible, portable service deployment |
| Slower to provision and scale | Fast to build, start, and scale horizontally |

This project uses Docker because it is well suited for orchestrating multiple cooperating services in a reproducible, resource-efficient way, which aligns precisely with the project's goals.

#### Secrets vs Environment Variables

| Docker Secrets | Environment Variables |
|---------------|----------------------|
| Stored as files mounted at `/run/secrets/` | Injected into the process environment |
| Not visible via `docker inspect` or `env` commands | Visible via `docker inspect` and to any child process |
| Recommended for sensitive data (passwords, tokens) | Suitable for non-sensitive configuration |
| Supported natively by Docker Compose `secrets:` block | Supported via `env_file:` or `environment:` |

This project uses Docker secrets for all passwords (`db_password`, `db_root_password`, WordPress admin credentials), keeping them out of environment variables and out of version control.

#### Docker Network vs Host Network

| Docker Network (bridge) | Host Network |
|------------------------|-------------|
| Containers communicate via a virtual private network | Containers share the host's network namespace directly |
| Full DNS resolution by container name | No container name DNS — must use `localhost` |
| Strong isolation: only exposed ports reach the host | No isolation — all ports are exposed to the host |
| Recommended for multi-service stacks | Only useful for performance-critical single-container scenarios |

This project uses a custom `bridge` network named `inception`. Only Nginx exposes port `443` to the outside world; MariaDB and WordPress are entirely internal to the Docker network.

#### Docker Volumes vs Bind Mounts

| Docker Volumes | Bind Mounts |
|---------------|-------------|
| Managed by Docker, stored under `/var/lib/docker/volumes/` | Mapped directly to a host path you specify |
| Portable and easy to back up via Docker CLI | Direct visibility and editability from the host filesystem |
| Preferred for production isolation | Preferred when host-side access to data is needed |
| Less intuitive for manual inspection | Easier to inspect, back up, and restore manually |

This project uses **named volumes backed by bind mounts** (via `driver_opts: type: none, o: bind`). This gives the benefits of Docker volume syntax in Compose while storing data at predictable host paths (`/home/ylima/data/db` and `/home/ylima/data/wordpress`), which is required by the project subject.

---

## Instructions

### Prerequisites

- Linux host with **Docker** and **Docker Compose** (v2) installed
- `sudo` privileges (needed to edit `/etc/hosts` and create data directories)
- `make` installed

### Configuration

1. Clone the repository and enter the project directory:
   ```bash
   git clone <repo-url>
   cd inception/inception
   ```

2. Review and adjust `srcs/.env` if needed (domain name, WordPress users, etc.).

3. Populate the secret files inside `secrets/`:
   ```
   secrets/db_password.txt        # MariaDB user password
   secrets/db_root_password.txt   # MariaDB root password
   secrets/credentials.txt        # WordPress admin credentials (format: user:password)
   ```
   > **These files must NOT be committed to Git.**

### Build and Run

```bash
make
```

This single command will:
- Create the host data directories (`/home/ylima/data/db` and `/home/ylima/data/wordpress`)
- Add `ylima.42.fr` to `/etc/hosts` if not already present
- Build all Docker images and start all containers in detached mode

### Access

Open your browser and navigate to:

```
https://ylima.42.fr
```

> The TLS certificate is self-signed, so your browser will show a security warning — this is expected. Accept the exception to proceed.

WordPress admin panel: `https://ylima.42.fr/wp-admin`

### Makefile Targets

| Target | Description |
|--------|-------------|
| `make` / `make all` | Build images and start all containers |
| `make down` | Stop and remove containers (volumes and images are kept) |
| `make re` | `down` + `all` (full restart) |
| `make clean` | Stop containers and remove all volumes and images |
| `make fclean` | `clean` + delete host data directories |
| `make logs` | Follow live logs from all containers |
| `make shell-db` | Open a MariaDB shell as root |
| `make shell-wp` | Open a bash shell inside the WordPress container |

---

## Resources

### Official Documentation
- [Docker Docs — Overview](https://docs.docker.com/)
- [Docker Compose reference](https://docs.docker.com/compose/compose-file/)
- [Docker Secrets](https://docs.docker.com/engine/swarm/secrets/)
- [Nginx documentation](https://nginx.org/en/docs/)
- [MariaDB documentation](https://mariadb.com/kb/en/documentation/)
- [WordPress CLI (WP-CLI)](https://wp-cli.org/)
- [PHP-FPM configuration](https://www.php.net/manual/en/install.fpm.configuration.php)

### Articles & Tutorials
- [How Docker Networking Works](https://docs.docker.com/network/)
- [Docker Volumes vs Bind Mounts](https://docs.docker.com/storage/volumes/)
- [TLS/SSL with Nginx](https://nginx.org/en/docs/http/configuring_https_servers.html)
- [Understanding Docker Secrets](https://docs.docker.com/engine/swarm/secrets/)

### AI Usage

AI assistance (Claude by Anthropic) was used during this project for the following tasks:

- **Debugging**: Diagnosing container startup failures (e.g. `exec format error` from Docker Buildx, PHP-FPM socket path mismatches, MariaDB initialization race conditions).
- **Configuration review**: Reviewing Nginx SSL configuration and PHP-FPM pool settings (`www.conf`) for correctness.
- **Shell scripting**: Reviewing and improving the WordPress entrypoint script (`setup_wp.sh`), particularly around secret file reading and WP-CLI invocation order.
- **Documentation**: Drafting and structuring this README, USER_DOC.md, and DEV_DOC.md.

AI was **not** used to write core project logic from scratch — all Dockerfiles, configuration files, and scripts were written by the project author and AI was consulted as a debugging and review tool.
