# Homelab

Personal homelab running on a **Samsung Galaxy Book2 Pro** (Intel i7, 16 GB RAM) with **Ubuntu Server 26.04.1 LTS** (`192.168.50.10` static via Netplan).

## Current Stack

All services run on Docker Engine + Docker Compose behind Caddy on a shared external `proxy` network:

- **Caddy** (`caddy:2.11-alpine`) — Reverse proxy with local HTTPS (`tls internal`) for `*.home.arpa`
- **Dockhand** (`fnsys/dockhand:v1.0.60`) — Container management & GitOps (`https://dockhand.home.arpa`)
- **Vaultwarden** (`vaultwarden/server:latest`) — Self-hosted password manager (`https://vault.home.arpa`, deployed via Dockhand GitOps)
- **AdGuard Home** (`adguard/adguardhome:v1.0.0`) — Network-wide DNS ad/tracking blocking & `*.home.arpa` DNS rewrites (`https://adguard.home.arpa`, `192.168.50.10:53` TCP/UDP, deployed via Dockhand GitOps)

## Networking & Backups

- **DNS:** Asus RT-AX88U router DHCP distributes `192.168.50.10` as the LAN DNS server; AdGuard Home rewrites `*.home.arpa` to `192.168.50.10`.
- **Remote Access (Tailscale):** Runs on the Ubuntu host as a **Subnet Router** (`192.168.50.0/24`) with `192.168.50.10` set as the Tailscale global DNS (*Override DNS servers*), giving remote devices access to `*.home.arpa` services and AdGuard DNS without router port forwarding.
- **TLS Trust:** Caddy's internal root CA (`root.crt`) is installed on client devices (Windows Trusted Root & Android CA store) for Bitwarden browser extension and mobile app access.
- **Backups:** Nightly cron job (`0 3 * * *`) runs `scripts/backup-vaultwarden.sh`, encrypting Vaultwarden data with GPG (AES-256) and uploading to Google Drive via `rclone` (`v1.76.0`).

## Repository Structure

```text
├── scripts/
│   └── backup-vaultwarden.sh  # Nightly encrypted Vaultwarden backup
└── stacks/
    ├── adguard/               # AdGuard Home DNS & ad-blocker (Dockhand GitOps)
    ├── caddy/                 # Reverse proxy & Caddyfile
    ├── dockhand/              # Docker UI (local CLI-managed stack)
    └── vaultwarden/           # Password vault (Dockhand GitOps)
```

> Persistent data for GitOps stacks lives outside the repo under `/home/ak/homelab-data/` (and Dockhand uses the external `dockhand_dockhand_data` volume).

