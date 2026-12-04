# Directly install my dear without the need for an IP list
</p> 
<h2 align="center"> Supported Linux Distribution</h2>
<p align="center"><img src="https://d33wubrfki0l68.cloudfront.net/5911c43be3b1da526ed609e9c55783d9d0f6b066/9858b/assets/img/debian-ubuntu-hover.png"></p> 
<p align="center"><img src="https://img.shields.io/static/v1?style=for-the-badge&logo=debian&label=Debian%2011&message=Bullseye&color=purple"> <img src="https://img.shields.io/static/v1?style=for-the-badge&logo=debian&label=Debian%2012&message=Bookworm&color=purple">  <img src="https://img.shields.io/static/v1?style=for-the-badge&logo=ubuntu&label=Ubuntu%2022.04&message=Lts&color=red"> <img src="https://img.shields.io/static/v1?style=for-the-badge&logo=ubuntu&label=Ubuntu%2024.04&message=Lts&color=red">
</p>
</div>

# Required
<br>
- DOMAIN (MUST): enter it when setup asks; point its A record to this VPS before continuing<br>
- Debian 11/12<br>
- Ubuntu 22.04/24.04 LTS<br>
- CPU MIN 1 CORE<br>
- 1GB of RAM<br>
- DNS records are created manually; no API keys are used or stored<br>
<br>

# Protocols
<br>
- SlowDNS SSH             : ALL Port SSH<br>
- OpenSSH                 : 22<br>
- OpenVPN                 : TCP 1194, UDP 2200, SSL 990<br>
- Stunnel5                : 443, 445<br>
- Dropbear                : 443, 109, 143<br>
- SSH Websocket TLS       : 443<br>
- SSH Websocket HTTP      : 8880<br>
- Websocket OpenVPN       : 2086<br>
- Squid Proxy             : 3128, 8080<br>
- Badvpn                  : 7100, 7200, 7300<br>
- Nginx                   : 89<br>
- Wireguard               : 7070<br>
- L2TP/IPSEC VPN          : 1701<br>
- PPTP VPN                : 1732<br>
- SSTP VPN                : 444<br>
- Shadowsocks-R           : 1443-1543<br>
- SS-OBFS TLS             : 2443-2543<br>
- SS-OBFS HTTP            : 3443-3543<br>
- XRAYS Vmess TLS         : 8443<br>
- XRAYS Vmess None TLS    : 80<br>
- XRAYS Vless TLS         : 8443<br>
- XRAYS Vless None TLS    : 80<br>
- XRAYS Trojan            : 2083<br>
- XRAYS VMESS GRPC        : 1180<br>
- XRAYS VLESS GRPC        : 2280<br>
- OHP SSH                 : 8181<br>
- OHP Dropbear            : 8282<br>
- OHP OpenVPN             : 8383<br>
- TrojanGo                : 2087<br>
<br>

# DNS Tunnel (optional)
<br>
SlowDNS and iodine both answer on UDP/53, so only one can be active at a time.
`dnsmenu` (main menu option 19) installs and switches between them.<br>
<br>
- Install: prompted at the end of `setup.sh`, or `install-iodine` any time<br>
- Custom zone/NS: `install-iodine --zone ns-eu.example.com --ns example.com`<br>
- Switch to iodine: `dns-tunnel use iodine` (UDP/53 -> 5311)<br>
- Switch back: `dns-tunnel use slowdns` (UDP/53 -> 5300, default)<br>
- Disable redirect: `dns-tunnel use off`<br>
- Status: `dns-tunnel status`<br>
<br>
iodine needs `/dev/net/tun` on the VPS and **root on the client**. It is a full
IP tunnel (10.66.66.0/24), so all protocols work. Android clients need root;
there is no non-root iodine client. The choice is persisted at boot by
`dns-tunnel-apply.service`, even if `sl-fix` rewrites `/etc/rc.local`.<br>
<br>
DNS records for iodine (manual, no API):<br>
```
A   example.com     -> VPS IPv4      (already present for the web domain)
NS  i.example.com   -> example.com
```
Do not reuse `ns.example.com` as the iodine zone: SlowDNS already cuts that
name. Use a different name (e.g. `ns-eu.example.com`). The NS target must
already resolve to this VPS; the apex is easiest, and no A record is needed for
the tunnel zone itself.<br>

# Service Information
<br>
- Timezone : Asia/Jakarta (GMT +7)<br>
- Fail2Ban : [ON]<br>
- Dflate : [ON]<br>
- IPtables : [ON]<br>
- Auto-Reboot : [ON]<br>
- IPv6 : [OFF]<br>
- Autoreboot On 05.00 GMT +7<br>
- Auto Delete Expired Accounts<br>
- FEATURE Backup DELETE PERMANENT<br>
<br>

# Install
- Step 1 Update
```
apt-get update && apt-get upgrade -y && apt-get dist-upgrade -y && reboot
```
- Step 2 Install
```
rm -f setup.sh && apt-get update -y && apt-get upgrade -y && apt-get install -y bzip2 gzip coreutils screen curl unzip ca-certificates python3 python-is-python3 && wget https://raw.githubusercontent.com/KurosakiTG/autoset/master/setup.sh && chmod +x setup.sh && sed -i -e 's/\r$//' setup.sh && screen -S setup ./setup.sh
```

# Telegram
[![Telegram-chat](https://img.shields.io/badge/Chat-Telegram-blue)](https://t.me/NeonShield/)

# Donate
[![PayPal donate button](https://img.shields.io/badge/Donate-PayPal-yellow)](https://paypal.me/.......)
[![QRIS donate button](https://img.shields.io/badge/Donate-QRIS-red)](https://raw.githubusercontent.com/givpn/AutoScriptXray/master/image/qris-givpn.jpg)
[![Bitcoin donate button](https://img.shields.io/badge/Donate-Bitcoin-orange)](https://www.blockchain.com/explorer/addresses/btc/3.....)
[![Ethereum donate button](https://img.shields.io/badge/Donate-Ethereum-blue)](https://www.blockchain.com/explorer/addresses/eth/0x3eb09df9a72e8e333e202116ff3eb348b3ebf554)
# List Donate
[![donate button](https://img.shields.io/badge/List-Donate-green)](https://github.com/givps/donate)
<!-- <a href="https://www.digitalocean.com/?refcode=8a474003bf18&utm_campaign=Referral_Invite&utm_medium=Referral_Program&utm_source=badge"><img src="https://web-platforms.sfo2.cdn.digitaloceanspaces.com/WWW/Badge%201.svg" alt="DigitalOcean Referral Badge" /></a> -->
# ATTENTION READ CAREFULLY
- NOT FOR SALE BECAUSE I GET IT FREE FROM THE INTERNET
- USE IT WISELY
# END MESSAGE
- THANK YOU FOR TAKING THE TIME TO READ AND SORRY IF THERE ARE IMPERFECT WORDS
- BECAUSE I AM ALSO A HUMAN WHO DOESN'T ESCAPE MISTAKES

# LICENSE
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

<p align="center">
  <a><img src="https://img.shields.io/badge/Kurosaki-Autoset%202023-blue" style="max-width:200%;">
    </p>
