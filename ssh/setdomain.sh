#!/bin/bash
# Manually configured domain. No API keys and no DNS provider automation.

IPV4="$(curl -fsS --max-time 10 https://ipv4.icanhazip.com 2>/dev/null || wget -qO- -T 10 https://ipv4.icanhazip.com 2>/dev/null || echo '')"

clear
echo "============================================================"
echo "              DOMAIN SETUP (MANUAL DNS)"
echo "============================================================"
echo "VPS IPv4       : ${IPV4:-unknown}"
echo
echo "Enter the domain you want this VPS to use."
echo "Example        : vpn.example.com"
echo
read -rp "Domain         : " DOMAIN

DOMAIN="$(printf '%s' "${DOMAIN}" | tr -d '[:space:]')"
DOMAIN="${DOMAIN#http://}"
DOMAIN="${DOMAIN#https://}"
DOMAIN="${DOMAIN%%/*}"
DOMAIN="${DOMAIN%%:*}"
DOMAIN="${DOMAIN%.}"

if [[ -z "${DOMAIN}" || ! "${DOMAIN}" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]]; then
	echo "ERROR: invalid domain." >&2
	exit 1
fi

NS_DOMAIN="ns.${DOMAIN}"

mkdir -p /etc/xray /etc/v2ray /var/lib/crot /var/crot

printf '%s\n' "${DOMAIN}" > /etc/xray/domain
printf '%s\n' "${DOMAIN}" > /etc/v2ray/domain
printf '%s\n' "${DOMAIN}" > /root/domain
printf '%s\n' "${NS_DOMAIN}" > /root/nsdomain
printf 'IP="%s"\nIP2="%s"\nPUBLIC_IP="%s"\n' "${DOMAIN}" "${DOMAIN}" "${IPV4}" > /var/lib/crot/ipvps.conf
cp -f /var/lib/crot/ipvps.conf /var/crot/ipvps.conf 2>/dev/null || true

echo
echo "Domain saved   : ${DOMAIN}"
echo "SlowDNS NS     : ${NS_DOMAIN}"
echo
echo "Create these DNS records manually before continuing:"
echo "  A     ${DOMAIN}    -> ${IPV4:-<this VPS IP>}"
echo "  NS    ${NS_DOMAIN} -> ${DOMAIN}"
echo
echo "If your DNS provider requires a glue A record for the NS host, also add:"
echo "  A     ${NS_DOMAIN} -> ${IPV4:-<this VPS IP>}"
echo
echo "The certificate installer uses port 80, so the A record must resolve"
echo "to this VPS before the installer issues the certificate."
echo
read -rp "Press Enter when DNS is ready: " _ready
