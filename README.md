# Homelab

Personal homelab running on a **Samsung Galaxy Book2 Pro** (Intel i7, 16 GB RAM) with **Ubuntu Server 26.04.1 LTS** (`192.168.50.10` static via Netplan).

## Current Stack

All services run on Docker Engine + Docker Compose behind Caddy on a shared external `proxy` network:

- **Caddy** (`caddy:2.11-alpine`) — Reverse proxy with local HTTPS (`tls internal`) for `*.home.arpa`
- **Dockhand** (`fnsys/dockhand:latest`) — Container management & GitOps (`https://dockhand.home.arpa`)
- **Vaultwarden** (`vaultwarden/server:latest`) — Self-hosted password manager (`https://vault.home.arpa`)

## Repository Structure

```text
stacks/
├── caddy/         # Reverse proxy & Caddyfile
├── dockhand/      # Docker UI (local bootstrap stack)
└── vaultwarden/   # Password vault (vw-data/ is gitignored)
```
