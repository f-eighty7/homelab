# Homelab

Personal homelab running on a **Samsung Galaxy Book2 Pro** (Intel i7, 16 GB RAM) with **Ubuntu Server 26.04.1 LTS** (`192.168.50.10` static via Netplan).

## Current Stack

Most services run on Docker Engine + Docker Compose behind Caddy on a shared external `proxy` network:

- **Caddy** (`caddy:2.11-alpine`) — Reverse proxy with local HTTPS (`tls internal`) for `*.home.arpa`
- **Dockhand** (`fnsys/dockhand:v1.0.60`) — Container management & GitOps (`https://dockhand.home.arpa`)
- **Vaultwarden** (`vaultwarden/server:latest`) — Self-hosted password manager (`https://vault.home.arpa`, deployed via Dockhand GitOps)
- **AdGuard Home** (`adguard/adguardhome:v1.0.0`) — Network-wide DNS ad/tracking blocking & `*.home.arpa` DNS rewrites (`https://adguard.home.arpa`, `192.168.50.10:53` TCP/UDP, deployed via Dockhand GitOps)
- **Monitoring Stack** (deployed via Dockhand GitOps):
  - **Prometheus** (`prom/prometheus:v3.16.0`) — Metrics scraping & time-series storage (`https://prometheus.home.arpa`)
  - **Node Exporter** (`quay.io/prometheus/node-exporter:v1.13.1`) — Host CPU, memory, disk & WiFi metrics (`network_mode: host`, port `9100`)
  - **cAdvisor** (`ghcr.io/google/cadvisor:v0.61.1`) — Per-container CPU, memory & network metrics
  - **Grafana** (`grafana/grafana:13.3.2`) — Real-time dashboards (`https://grafana.home.arpa`, dashboards `1860` & `14282`)
- **PS5 Save Backup** (`garethflowers/ftp-server:0.10.0`) — LAN-only passive plain FTP server (`192.168.50.10:21`, passive ports `40000-40009/tcp`, `FTP_PASS` stored as a Dockhand secret) for [Garlic SaveMgr](https://github.com/earthonion/garlic-savemgr), saving encrypted ZIP archives to `/home/ak/homelab-data/ps5-saves` (deployed via Dockhand GitOps; do not port-forward)

## Networking & Backups

- **DNS:** Asus RT-AX88U router DHCP distributes `192.168.50.10` as the LAN DNS server; AdGuard Home rewrites `*.home.arpa` to `192.168.50.10`. See [docs/dns-rewrites-vpn.md](docs/dns-rewrites-vpn.md) for how `*.home.arpa` behaves with Mullvad VPN and Tailscale.
- **Firewall (UFW):** Active on Ubuntu (`OpenSSH` allowed; host port `9100/tcp` for `node_exporter` restricted to the Docker `proxy` subnet `172.19.0.0/16`).
- **Remote Access (Tailscale):** Runs on the Ubuntu host as a **Subnet Router** (`192.168.50.0/24`) with `192.168.50.10` set as the Tailscale global DNS (*Override DNS servers*), giving remote devices access to `*.home.arpa` services and AdGuard DNS without router port forwarding.
- **TLS Trust:** Caddy's internal root CA (`root.crt`) is installed on client devices (Windows Trusted Root & Android CA store) for Bitwarden browser extension and mobile app access.
- **Backups:**
  - **Vaultwarden:** Nightly cron job (`0 3 * * *`) runs `scripts/backup-vaultwarden.sh`, encrypting Vaultwarden data with GPG (AES-256) and uploading to Google Drive via `rclone` (`v1.76.0`).
  - **PS5 Saves:** Nightly cron job (`30 3 * * *` UTC) runs `rclone copy /home/ak/homelab-data/ps5-saves remote:ps5-saves --exclude "*.tmp"` (preserving Drive copies) and removes local `.zip` files older than 30 days only after a successful upload (`&& find ... -mtime +30 -print -delete`).

## Repository Structure

```text
├── docs/
│   └── dns-rewrites-vpn.md    # How *.home.arpa DNS rewrites work with Mullvad/Tailscale
├── scripts/
│   └── backup-vaultwarden.sh  # Nightly encrypted Vaultwarden backup
└── stacks/
    ├── adguard/               # AdGuard Home DNS & ad-blocker (Dockhand GitOps)
    ├── caddy/                 # Reverse proxy & Caddyfile
    ├── dockhand/              # Docker UI (local CLI-managed stack)
    ├── monitoring/            # Prometheus, Node Exporter, cAdvisor & Grafana (Dockhand GitOps)
    ├── ps5-backup/            # vsftpd FTP server for PS5 Garlic SaveMgr (Dockhand GitOps)
    └── vaultwarden/           # Password vault (Dockhand GitOps)
```

> Persistent data for GitOps stacks lives outside the repo under `/home/ak/homelab-data/` (and Dockhand uses the external `dockhand_dockhand_data` volume).

