# pihole-ha

Ansible for a home DNS that keeps working when one box dies: two Raspberry Pis running Pi-hole and Unbound behind one keepalived VIP, plus a nightly backup. The repo is the desired state. `./ha` checks it, applies it and upgrades the Pis one at a time without the house losing DNS.

```
 router DHCP hands out one DNS server: 192.168.50.53 (the VIP)
                 |
     VIP 192.168.50.53 (keepalived, VRRP id 53)
       /                            \
 pihole1 192.168.50.11            pihole2 192.168.50.12
 MASTER 150, primary              BACKUP 100, replica (runs nebula-sync)
 Pi-hole + Unbound                Pi-hole + Unbound
```

The addresses above are the example in `inventory/`. The story behind it, with the snags, is on [andresvalero.tech](https://andresvalero.tech).

## No support, no warranty

This is my own home setup, shared so you can use it, copy it and change it freely. I don't offer support, I don't take feature requests, and I'm not responsible for what it does to your network, your Pis or your data. It changes DNS for your whole house: read the playbooks, run `./ha diff` first, and keep a way back. See [LICENSE](LICENSE) (MIT).

## What you need first

- Two Raspberry Pis on Raspberry Pi OS Lite 64-bit (Debian 13, trixie), wired, with static IPs outside the router's DHCP range.
- Pi-hole v6 installed on both (`curl -sSL https://install.pi-hole.net | bash`). The repo configures Pi-hole, it does not install it.
- SSH with a key and passwordless sudo on both Pis, from the machine that runs `./ha` (the backup host).
- A free address for the VIP, also outside the DHCP range.
- A certificate your systems trust on both Pis, for `pihole1` and `pihole2` under `lab_domain`. nebula-sync talks HTTPS and checks it. The repo does not install it.
- Optional: Tailscale, logged in on both Pis. Set `tailscale_enabled: false` if you don't use it.

## Setup

```sh
uv tool install ansible-core
cp -r inventory inventory.local          # your real addresses go here, it is gitignored
cp inventory.local/group_vars/all/secrets.example.yml inventory.local/group_vars/all/secrets.yml
chmod 600 inventory.local/group_vars/all/secrets.yml   # then fill it in
./ha check
./ha diff
```

`./ha` uses `inventory.local/` when it exists and falls back to the example in `inventory/`.

## Commands

| Command | What it does | Changes anything? |
|---|---|---|
| `./ha check` | Health report: services, who holds the VIP, DNS answers from outside, versions and pending updates, last failover, last sync, backup age | No |
| `./ha diff` | Shows where the Pis differ from the repo | No |
| `./ha apply` | Makes the Pis match the repo, one Pi at a time, replica first. Each Pi must answer DNS before the next one is touched | Yes |
| `./ha upgrade` | OS packages and `pihole -up`, one Pi at a time. The Pi hands the VIP away first and gets it back only after it answers again | Yes |
| `./ha drill` | Failover test: stops Pi-hole on the VIP holder for 30 s while the backup host asks the VIP every 0.5 s, then counts failures | Briefly |

If `upgrade` fails halfway, it stops with keepalived off on that Pi, so the other Pi keeps the VIP. Fix the Pi, then `./ha apply` turns keepalived back on.

## What the repo manages

| Role | Where | What |
|---|---|---|
| base | Pis | `dig`, curl, wifi off in firmware. Checks the static IP, gateway and DNS but does not change them: `nmcli device reapply` drops the VIP for a moment |
| unbound | Pis | Resolver on 127.0.0.1:5335, DNSSEC validation. Recursive by default; set `unbound_forward_tls` to forward over DNS over TLS instead |
| pihole | Pis | Settings through `pihole-FTL --config`: upstream, listening mode, local records, `local=` for the lab domain, DB interval, app_sudo, HTTP redirected to HTTPS |
| keepalived | Pis | VIP, priorities, health check (Pi-hole and Unbound, neither needs the internet), config file mode 600 |
| log2ram | Pis | `/var/log` in RAM to save the SD cards, started again after package upgrades |
| tailscale | Pis | Package, forwarding, subnet route, tailnet DNS off. Login stays manual |
| nebula_sync | replica | Hourly selective sync from the primary over HTTPS, release checksum pinned |
| backup | backup host | Daily Teleporter backup of both Pis, 30 kept per Pi |

**Local DNS records live in `group_vars/all/main.yml`.** Records added in the Pi-hole web page get replaced on the next `apply`. Blocklists, allow/deny lists and groups stay in the web page on the primary: nebula-sync copies them to the replica every hour.

## Secrets

`secrets.yml` holds the VRRP password and the two nebula-sync app passwords. It is gitignored and mode 600. `secrets.example.yml` shows the keys. Tasks that write these files run with `diff: false`, so `./ha diff` never prints them.

VRRP `PASS` auth only uses the first 8 characters and travels in plain text. Its job is to keep two keepalived setups on the same network apart, nothing more.

## Rebuilding a Pi

Not automated yet:

1. Flash Raspberry Pi OS Lite 64-bit with Raspberry Pi Imager: hostname, user, SSH key.
2. Static IP with `nmcli` and passwordless sudo for your user.
3. Install Pi-hole, then restore the newest Teleporter zip from the backup host. Install the certificate (`/etc/pihole/tls.pem`).
4. Optional: `sudo tailscale up --advertise-routes=<your LAN> --accept-dns=false`, then approve the route and disable key expiry in the admin console.
5. `./ha apply` does the rest.

## License

MIT, see [LICENSE](LICENSE). Use it at your own risk.
