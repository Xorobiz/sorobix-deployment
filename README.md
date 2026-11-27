# Sorobix Deployment

Docker Compose deployment for the Sorobix backend stack: a Traefik reverse proxy with automatic TLS, Redis, the Rust API, the WASM/formatting handler, and the legacy formatter service.

## Architecture

| Service | Public route | Purpose |
| --- | --- | --- |
| `traefik` | ports 80/443 | TLS termination and host/path routing |
| `redis` | internal only | compile-result cache for the handler |
| `sorobix-api-rs` | `/api` | account, compile, deploy, and invoke API |
| `wasm-handler` | `/ws` | WebSocket formatting and compilation |
| `sorobix-formatter` | `/formatter` | legacy REST formatter (prefix stripped by Traefik) |

The `sorobix-ci` submodule pins a separate deployment daemon. It is not required to run the stack manually.

## Prerequisites

- Git
- Docker Engine with Compose v2 (`docker compose`)
- A public DNS record for `DOMAIN` pointing at this host
- Ports 80 and 443 available
- An email address for Let's Encrypt notifications

## Quick start

```bash
git clone --recurse-submodules https://github.com/Xorobiz/sorobix-deployment.git
cd sorobix-deployment
cp .env.example .env
```

Edit `.env` and set at least `DOMAIN` and `ACME_EMAIL`. Then run:

```bash
./run.sh
```

`run.sh` creates `traefik/acme.json` with mode `600`, clones or updates the upstream repositories, builds the two local images, and starts the stack. It is safe to run again; it updates existing checkouts with `git pull --ff-only` instead of blindly cloning.

If you already have images and only need to start the stack:

```bash
mkdir -p traefik && touch traefik/acme.json && chmod 600 traefik/acme.json
docker compose up --detach
```

## Configuration

Copy `.env.example` to `.env` and adjust:

| Variable | Default | Description |
| --- | --- | --- |
| `DOMAIN` | `backend.sorobix.xyz` | Host used by all Traefik routers |
| `ACME_EMAIL` | required | Let's Encrypt contact email |
| `WASM_HANDLER_IMAGE` | `wasm-handler:latest` | locally built handler image |
| `SOROBIX_API_IMAGE` | `sorobix-api-rs:latest` | locally built API image |
| `SOROBIX_FORMATTER_IMAGE` | `sorobix-formatter:latest` | formatter image |
| `WASM_HANDLER_REPO` | Xorobiz/wasm-handler | upstream clone URL |
| `SOROBIX_API_REPO` | Xorobiz/sorobix-api | upstream clone URL |
| `TRAEFIK_IMAGE` | `traefik:v2.11` | reverse proxy image |
| `TRAEFIK_LOG_LEVEL` | `INFO` | proxy log level |
| `REDIS_IMAGE` | `redis:7-alpine` | cache image |
| `WS_PORT` | `3001` | handler listen port |
| `REDIS_PASSWORD` | empty | Redis password (empty on the internal network) |
| `REDIS_DB` | `0` | Redis database index |
| `REDIS_KEY_LIFETIME` | `24h` | compile cache TTL |

## Endpoints

- `https://$DOMAIN/api/` — API health/banner
- `https://$DOMAIN/ws/format` and `/ws/compile` — handler WebSockets
- `https://$DOMAIN/formatter` — legacy formatter REST endpoint
- `http://$DOMAIN` — redirects to HTTPS via the ACME challenge router

The Traefik dashboard is intentionally not exposed. Enable it only on a trusted network by adding the API router and protected entrypoint yourself.

## Operations

```bash
docker compose logs -f
docker compose ps
docker compose restart
docker compose down
```

To update a service, run `./run.sh` again. To rebuild only one image:

```bash
docker build -t wasm-handler:latest wasm-handler
docker compose up --detach --no-deps wasm-handler
```

Back up `traefik/acme.json` before moving the host; losing it forces certificate reissuance.

## Submodule

```bash
git submodule update --init --recursive
```

The pinned `sorobix-ci` revision expects `../run.sh` relative to its own directory, matching the layout created by this repository.

## Validation

```bash
bash -n run.sh
ACME_EMAIL=admin@example.com docker compose config --quiet
```

CI runs equivalent syntax and YAML validation on pushes and pull requests.

## Security notes

- Redis is not published to the host; only the API and handler reach it over the Compose network.
- The Docker socket is mounted read-only for Traefik service discovery. Treat Docker API access as privileged.
- `.env` and `traefik/acme.json` are gitignored and must never be committed.
- This deployment assumes trusted clients; the backend services do not provide authentication or rate limiting.

## License

MIT.
