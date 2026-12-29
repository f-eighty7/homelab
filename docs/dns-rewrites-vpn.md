# How DNS Rewrites Work with a VPN (`*.home.arpa`)

This homelab uses **AdGuard Home** (`192.168.50.10`) to rewrite every `*.home.arpa` domain to `192.168.50.10`, where **Caddy** routes the request to the right container.

If a PC has **Mullvad VPN** turned on and no entries in its `hosts` file, `*.home.arpa` stops resolving—even on your home LAN. Here is why, and how to fix it on a desktop PC.

---

## Why It Breaks

```text
Normal LAN (no VPN):
  PC ──(DNS :53)──► AdGuard (192.168.50.10) ──► "192.168.50.10" ──► Caddy ──► Service

With Mullvad VPN (default):
  PC ──(DNS :53 to 192.168.50.10)──X  BLOCKED by Mullvad DNS leak protection
  PC ──(DNS inside VPN tunnel)──────► Mullvad DNS ──► NXDOMAIN (doesn't know *.home.arpa)
```

- Mullvad routes **all** DNS inside the VPN tunnel and **blocks port 53 (TCP/UDP) to every other IP**—including local LAN servers like `192.168.50.10`, even when Local Network Sharing is enabled.
- A PC that has entries in its `hosts` file still works because the OS checks `hosts` **before** sending any DNS query.

---

## 3 Ways to Fix It

### Option 1: Mullvad Custom DNS (best for a stationary desktop PC at home)

Route Mullvad's DNS queries to AdGuard Home on your LAN. No `hosts` file needed, and every new `*.home.arpa` service works automatically.

1. In Mullvad VPN, turn on **Local network sharing** (Settings → VPN settings).
2. Turn on **Use custom DNS server** (Settings → VPN settings → DNS content blockers / Custom DNS) and add `192.168.50.10`.

Or via CLI:

```bash
mullvad lan set allow
mullvad dns set custom 192.168.50.10
```

> **Note:** All DNS queries from that PC now go to `192.168.50.10` instead of Mullvad's DNS server. That works great on a stationary desktop at home (AdGuard handles both ad blocking and `*.home.arpa` rewrites), but on a laptop you would lose DNS when leaving home unless you switch Custom DNS off again.
> Because the desktop talks directly to `192.168.50.10` outside the tunnel, DNS queries leave the VPN tunnel inside your home LAN before AdGuard forwards upstream queries.

```text
Desktop PC (Mullvad + Custom DNS):
  PC ──(DNS :53)──► AdGuard (192.168.50.10) ──► "192.168.50.10" ──► Caddy ──► Service
  PC ──(HTTPS :443, LAN)──────────────────────────────────────────► Caddy ──► Service
```

### Option 2: Windows `hosts` file (keeps all other DNS inside Mullvad)

The OS resolves these names locally before DNS is ever called, so Mullvad's default DNS stays untouched.

Edit `C:\Windows\System32\drivers\etc\hosts` (as Administrator):

```text
192.168.50.10 vault.home.arpa
192.168.50.10 dockhand.home.arpa
192.168.50.10 adguard.home.arpa
192.168.50.10 prometheus.home.arpa
192.168.50.10 grafana.home.arpa
```

Downside: you must update the file on each device whenever you add a new service.

### Option 3: Tailscale (for remote access away from home)

This homelab already advertises `192.168.50.0/24` via Tailscale and sets `192.168.50.10` as the global nameserver (*Override DNS servers*). Devices without Mullvad active resolve `*.home.arpa` automatically from anywhere.

If Mullvad **and** Tailscale run at the same time on Windows:
- Exclude `tailscaled.exe` and `tailscale-ipn.exe` in **Mullvad Split Tunneling** so Tailscale traffic bypasses Mullvad.
- Mullvad's DNS leak protection still blocks port 53 to `192.168.50.10`—so use Option 1 or Option 2 alongside it.

---

## Quick Comparison

| Method | Needs `hosts` edits? | Works away from home? | Keeps non-LAN DNS inside Mullvad? |
| --- | :---: | :---: | :---: |
| **Mullvad Custom DNS** (`192.168.50.10`) | No | No (home LAN only) | No (uses AdGuard) |
| **Windows `hosts` file** | Yes (per service) | With Tailscale | Yes |
| **Tailscale only** (no Mullvad) | No | Yes | N/A |
