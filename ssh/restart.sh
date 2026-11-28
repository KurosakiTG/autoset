#!/bin/bash
# Color
RED='\033[0;31m'
NC='\033[0m'
GREEN='\033[0;32m'
ORANGE='\033[0;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
LIGHT='\033[0;37m'
MYIP=$(wget -qO- ipv4.icanhazip.com);
echo "Checking VPS"
clear
echo -e ""
echo -e "Starting Restart All Service"
sleep 2
systemctl stop ws-tls 2>/dev/null || true
systemctl start sslh 2>/dev/null || true
systemctl restart sslh 2>/dev/null || true
systemctl restart ssrmu 2>/dev/null || /etc/init.d/ssrmu restart 2>/dev/null || true
for svc in ws-tls ws-nontls xray vless-grpc vmess-grpc shadowsocks-libev \
           xl2tpd pptpd ipsec accel-ppp ws-ovpn wg-quick@wg0 ssh-ohp \
           dropbear-ohp openvpn-ohp trojan-go; do
  systemctl restart "$svc" >/dev/null 2>&1 || true
done
# ssh service is named "ssh" on Debian/Ubuntu; "sshd" on some derivatives
systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null || true
for svc in dropbear stunnel5 openvpn fail2ban cron nginx squid vnstat; do
  systemctl restart "$svc" >/dev/null 2>&1 || true
done
for port in 7100 7200 7300; do
  pkill -f "badvpn-udpgw --listen-addr 127.0.0.1:${port}" 2>/dev/null || true
  screen -dmS "badvpn${port}" badvpn-udpgw --listen-addr "127.0.0.1:${port}" --max-clients 1000
done
echo -e "Restart All Service Berhasil"
