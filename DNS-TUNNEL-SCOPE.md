# DNS Tunnel Modules — Scope (dnstt + iodine)

Status: **P1 + iodine implemented; dnstt deferred**
Target: `KurosakiTG/autoset` (master), Debian 11/12, Ubuntu 20.04/22.04/24.04
Related: `SLDNS/install-sldns`, `ssh/setdomain.sh`, `setup.sh`, `update/slowdnsmenu.sh`

> Decision (2026-12-04): ship **iodine only** for now. dnstt answers recorded for
> later: forward to SSH `:22`, commit amd64+arm64 binaries, prompt during setup.

---

## 1. Goal

Add an optional DNS-tunneling layer alongside the existing SlowDNS install, without
changing any current behavior for users who do not opt in.

Two candidates:

| Tool | Type | Packaging | Client root? | Mobile-friendly |
|------|------|-----------|--------------|-----------------|
| **dnstt** | TCP stream over DNS (DoH/DoT) | not packaged → ship static binary | no | partially (3rd-party plugins) |
| **iodine** | full IP tunnel over DNS | `apt install iodine` | **yes** (TUN) | no (root required) |

Recommendation: **dnstt primary, iodine optional**.

---

## 2. Current state (constraints we must respect)

1. **SlowDNS already owns UDP/53.**
   `sslh-fix/sl-fix` writes `/etc/rc.local` with:
   ```
   iptables -I INPUT -p udp --dport 5300 -j ACCEPT
   iptables -t nat -I PREROUTING -p udp --dport 53 -j REDIRECT --to-ports 5300
   ```
   `sldns-server` listens on `:5300`; the 53→5300 redirect is how external
   resolvers reach it. `SLDNS/iptables.sh`, `iptables53`, `iptables5300` do the
   same thing.

2. **Firewalling is iptables syntax**, which on Debian 11+/Ubuntu 22+ is
   nft-backed. Keep iptables syntax for consistency; do not rewrite the stack.

3. **Domain plumbing** is `ssh/setdomain.sh` → writes `/root/domain`,
   `/root/nsdomain` (`ns.<domain>`), `/etc/xray/domain`, etc. Manual DNS only,
   no API keys.

4. **Menus** are flat `/usr/bin/<cmd>` scripts listed in `COMMAND_MANIFEST`
   inside `setup.sh`; installers are run sequentially by `run_installer`.

5. **Status display** is `update/running.sh` (greps `systemctl status`).

---

## 3. Key finding: port 53 is single-tenant

An NS delegation always resolves to **port 53**. Two authoritative DNS servers
cannot both answer on `0.0.0.0:53`. Therefore:

- **SlowDNS, dnstt, and iodine cannot all be active at once** on one IPv4.
- The realistic model is **one active DNS tunnel per VPS**, selected from the menu.
- A zone-aware dispatcher (`dnsdist`) would allow sharing, but adds a dependency
  and a failure point for no real benefit here. Out of scope.

### Proposed toggle

```
/etc/dns-tunnel/active        # slowdns | dnstt | iodine | off
/usr/bin/dns-tunnel           # apply | use <mode> | status
/etc/systemd/system/dns-tunnel-apply.service
```

`dns-tunnel apply`:
1. delete any existing `PREROUTING -p udp --dport 53 -j REDIRECT` rule
2. read `/etc/dns-tunnel/active`
3. add `INPUT -p udp --dport <target> -j ACCEPT`
4. add `PREROUTING -p udp --dport 53 -j REDIRECT --to-ports <target>`
5. (ip6tables mirror when IPv6 is enabled)

`dns-tunnel use dnstt` also restarts the relevant units.

Persistence: `dns-tunnel-apply.service` is `After=rc-local.service`, so even if
`sl-fix` rewrites `/etc/rc.local` back to the SlowDNS redirect, the toggle
re-asserts the chosen mode at boot. No edits to `sl-fix` required.

Default when the file is absent: `slowdns` (preserves current behavior exactly).

---

## 4. Option A — dnstt (recommended)

Upstream: <https://www.bamsoftware.com/software/dnstt/> — public domain, Go.
Pinned version: **20260501** (record sha256 of the zip in `dns/dnstt/VERSION`).

### 4.1 What the user gets

- `dnstt-server` on the VPS, authoritative for a delegated zone.
- Tunnel terminates at `127.0.0.1:22` (SSH) → user runs `ssh -D` for SOCKS, or
  `ssh -L` for port forwards. Reuses the existing `addssh` account system for
  access control.
- Optional second profile forwarding to a local SOCKS proxy (3proxy/dante) if we
  want "connect and go" without SSH.

### 4.2 DNS records the user must create manually

Given `example.com` and VPS IP `203.0.113.2`:

```
A     example.com       -> 203.0.113.2        (already exists for the web domain)
NS    d.example.com     -> example.com        (new, dnstt zone)
```

- Use the apex (`example.com`) as the NS target, **not** `ns.example.com`:
  SlowDNS already cuts `ns.example.com`, so an A record there is shadowed by the
  tunnel zone.
- `example.com` is outside the delegated `d.example.com` zone, so **no glue
  record is needed**.
- `d` is deliberately 1 character (dnstt guidance: shorter zone = more payload).
- Do **not** use `ns.example.com` itself as the tunnel zone — SlowDNS already
  uses that name and the zones would collide.

If the provider is Cloudflare: add the `NS` record with "DNS only"; Cloudflare
supports subdomain delegation without glue when the NS host is elsewhere in the
same zone.

### 4.3 Server layout

```
/etc/dnstt/server.key          0600  (generated on install, never committed)
/etc/dnstt/server.pub          0644
/etc/dnstt/zone                d.example.com
/etc/dnstt/target              127.0.0.1:22
/etc/dnstt/client.conf         copy-paste block for the user
/usr/local/bin/dnstt-server
/usr/local/bin/dnstt-client     (shipped for self-test)
```

Unit `dnstt-server.service`:
```
ExecStart=/usr/local/bin/dnstt-server -udp :5310 \
  -privkey-file /etc/dnstt/server.key d.example.com 127.0.0.1:22
```
Bind `0.0.0.0`, not `127.0.0.1`: `REDIRECT` only rewrites the port, so the
packet still arrives addressed to the VPS IP. Unprivileged port + the 53→5310
redirect (same pattern as SlowDNS's 5300).
`-mtu 1232` default; expose as a menu knob if resolvers misbehave.

### 4.4 Keys

`dnstt-server -gen-key -privkey-file ... -pubkey-file ...` at install time,
exactly like the current SlowDNS keypair logic. Public key is printed and written
to `/etc/dnstt/client.conf`. **No keys in git.**

Security note: dnstt has a single server keypair, so anyone holding `server.pub`
+ the zone can open the tunnel. Access control therefore lives in **SSH auth**,
not in dnstt. This is why forwarding to `:22` is the right default.

### 4.5 Client usage (what we document)

Desktop/Linux:
```
dnstt-client -doh https://cloudflare-dns.com/dns-query \
  -pubkey-file server.pub d.example.com 127.0.0.1:7000
ssh -N -D 127.0.0.1:1080 -p 7000 -o HostKeyAlias=vps 127.0.0.1
```
Fallbacks when DoH is blocked: `-dot 1.1.1.1:853`, or `-udp 8.8.8.8:53`
(detectable — label it "last resort").

Android: no official app. Works through third-party Shadowsocks SIP003
plugins/forks (Mygod/dnstt-plugin-android). Document as unsupported/experimental.
This is the main gap vs. SlowDNS's ecosystem.

### 4.6 Install flow

- **Not** auto-run in `setup.sh` (needs extra DNS records the user may not want;
  keeps first boot identical to today).
- Installed from `dnsmenu` → "Install dnstt", which:
  1. verifies `/root/nsdomain` exists, derives `d.<domain>`
  2. preflight: `ss -lunp | grep :53` (warn if dnsmasq/bind holds it)
  3. installs binary, generates keys, writes unit
  4. `dns-tunnel use dnstt` (stops nothing; SlowDNS server may stay running on
     5300, it just stops receiving port-53 traffic)
  5. runs a self-test: `dnstt-client -udp 1.1.1.1:53 ...` + `nc` round-trip
  6. prints the two DNS records + client config

### 4.7 Failure modes to handle

| Symptom | Cause | Handling |
|---|---|---|
| tunnel dead, `dig NS` empty | NS record not created/propagated | print `dig` commands, re-test button |
| `bind: address already in use` on 5310 | reinstall | stop unit first |
| resolves but no data | resolver strips large responses | `-mtu 512` knob |
| works locally, not externally | provider blocks inbound UDP/53 | detect via external `dig`, warn |
| NXDOMAIN cached | TTL too high at provider | advise low TTL during setup |

---

## 5. Option B — iodine (optional)

Packaging: `iodine 0.7.0` in Debian 11/12 and Ubuntu 20.04/22.04/24.04
(`universe` on Ubuntu). `apt install iodine` — no build step, no binaries in git.

### 5.1 What it gives

A real IP tunnel: every protocol, not just TCP. Ideal for OpenWrt routers and
Linux clients. This is the closest thing to "Your Freedom DNS mode" for raw
internet access.

### 5.2 Server layout

```
/etc/iodine/password          0600 (generated)
/usr/sbin/iodined             (from apt)
```

Unit `iodined.service`:
```
ExecStart=/usr/sbin/iodined -f -c -P ${IODINE_PASSWORD} -p 5311 \
  ${IODINE_TUNNEL_IP}/24 ${IODINE_ZONE}
```
`iodined` 0.7.0 takes the tunnel IP as `ip/netmask` (there is no `-n` option).
Plus:
```
sysctl net.ipv4.ip_forward=1            (/etc/sysctl.d/99-dns-tunnel.conf)
iptables -t nat -A POSTROUTING -s 10.66.66.0/24 -o <iface> -j MASQUERADE
```
and the same 53→5311 redirect via `dns-tunnel`.

> Packaging gotcha (Ubuntu/Debian): the `iodine` package ships
> `iodined.service` masked (`/etc/systemd/system/iodined.service -> /dev/null`).
> `cat >` follows the symlink and writes into `/dev/null`, leaving the unit
> masked. `install-iodine` stops/disables/unmasks and removes the symlink first.

`install-iodine` accepts `--zone <tunnel zone> --ns <ns target>` for a custom
delegation (e.g. `--zone ns-eu.example.com --ns example.com`). The NS target
must already resolve to the VPS; the apex usually does.

### 5.3 Hard requirements / limits

- **`/dev/net/tun` must exist.** OpenVZ/LXC containers often lack it → abort with
  a clear message instead of a broken service.
- Client needs **root** (TUN). Android requires root → not usable for the typical
  "free internet on phone" audience.
- No DoH/DoT → trivially fingerprinted and blocked; slower than dnstt on lossy
  paths.
- Password auth (CHAP-like), older codebase (0.7.0, 2010-era).

### 5.4 Verdict

Include only if router/Linux clients matter. Otherwise it's a maintenance burden
that underperforms dnstt for the main use case.

---

## 6. Repo changes

```
dns/
  dnstt/
    install-dnstt
    VERSION                  # 20260501 + sha256
    bin/dnstt-server-linux-amd64
    bin/dnstt-client-linux-amd64
    bin/dnstt-server-linux-arm64      (optional)
    bin/dnstt-client-linux-arm64      (optional)
    dnstt-server.service
    dnstt-server.default
  iodine/
    install-iodine
    iodined.service
  dns-tunnel                 # mode toggle (shared)
  dns-tunnel-apply.service
  dnsmenu                    # menu entry point
update/
  dnsmenu.sh                 # menu logic (mirrors slowdnsmenu.sh style)
```

`setup.sh` `COMMAND_MANIFEST` additions (commands only, no installer run):

```
dnsmenu         update/dnsmenu.sh
install-dnstt   dns/install-dnstt
install-iodine  dns/install-iodine
dns-tunnel      dns/dns-tunnel
```

`update/running.sh`: add a `dnstt` / `iodined` status line, gated on the unit
existing so nothing changes for users who never install it.

Menu placement: new `dnsmenu` command + one line in `update/menu.sh`
("DNS Tunnel Manager"). Do **not** touch the existing SlowDNS menu entries.

Uninstall (menu option): stop+disable units, remove `/etc/dnstt` or
`/etc/iodine`, remove `dns-tunnel-apply.service`, set mode back to `slowdns`,
re-apply redirect, delete `/usr/local/bin/dnstt-*`.

---

## 7. Compatibility matrix

| Target | dnstt | iodine | Notes |
|---|---|---|---|
| Ubuntu 20.04 | ✅ static bin | ✅ 0.7.0 | glibc irrelevant (CGO off) |
| Ubuntu 22.04 | ✅ | ✅ | |
| Ubuntu 24.04 | ✅ | ✅ | verify no systemd-resolved clash on 0.0.0.0:53 |
| Debian 11 | ✅ static bin | ✅ | Go 1.15 too old → **must ship binaries** |
| Debian 12 | ✅ | ✅ | |

Why binaries: dnstt is Go and Debian 11's `golang` is 1.15. Installing an
official Go toolchain at runtime adds ~70 MB and build time. Committing static
`CGO_ENABLED=0` binaries matches the existing `SLDNS/sldns-server` precedent and
keeps installs offline-fast. Build recipe + sha256 documented in `VERSION`.

---

## 8. Security / abuse notes (document in README)

- DNS tunneling is commonly used to bypass ISP billing; this may violate the
  user's ISP terms and the VPS provider's AUP. State it plainly.
- Providers may rate-limit or flag inbound UDP/53. Recommend a low-profile MTU
  and a dedicated subdomain so abuse is containable.
- dnstt's shared keypair means the tunnel is only as private as the zone name +
  pubkey. Real auth = SSH accounts.
- iodine exposes an IP tunnel; without NAT rules it's a routing hazard. Never
  enable `ip_forward` globally without the scoped MASQUERADE rule.
- No secrets in git: keys/passwords generated at install, `chmod 600`.

---

## 9. Test plan

Per target OS:

1. Fresh install → verify SlowDNS still works unchanged (regression).
2. Install dnstt from menu → `systemctl status dnstt-server` active.
3. External: `dig NS d.example.com @1.1.1.1` returns `ns.example.com`.
4. `dig test.d.example.com @1.1.1.1` reaches the server (NOERROR/SERVFAIL from
   dnstt, not NXDOMAIN from the parent zone).
5. `dnstt-client -udp 1.1.1.1:53 ...` → `ssh -p 7000` login succeeds.
6. `dns-tunnel use slowdns` → SlowDNS works again; dnstt stops receiving.
7. `dns-tunnel use dnstt` → dnstt works again.
8. Reboot → selected mode persists even after `sl-fix` rewrites rc.local.
9. Uninstall → no leftover rules/units; SlowDNS intact.
10. iodine: same, plus `ip a show dns0`, NAT works, `ip_forward` scoped.

Negative tests: no `/dev/net/tun`; port 53 held by dnsmasq; NS not propagated;
provider blocks 53.

---

## 10. Phases & effort

| Phase | Scope | Size |
|---|---|---|
| P1 | `dns-tunnel` toggle + `dns-tunnel-apply.service` + rc.local coexistence | S |
| P2 | dnstt installer, keys, unit, self-test, menu, docs | M |
| P3 | iodine installer + TUN/forwarding/NAT handling | S |
| P4 | client config output (QR/text), README, running.sh status | S |
| P5 | matrix testing on 5 targets | M |

---

## 11. Open decisions

1. **dnstt only, or dnstt + iodine?** (recommend dnstt first, iodine as P3)
2. **Tunnel target:** SSH (`:22`, reuses `addssh`) vs local SOCKS proxy vs both?
3. **Zone label:** `d.<domain>` (recommended) vs reuse `ns.<domain>` (collides
   with SlowDNS — not recommended).
4. **Binaries:** commit static amd64 only, or amd64 + arm64?
5. **Auto-install during `setup.sh`?** (recommend: no, menu-only)
