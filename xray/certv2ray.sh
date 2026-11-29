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
# Getting
MYIP=$(wget -qO- ipv4.icanhazip.com);
echo "Checking VPS"
clear
echo start
sleep 0.5
source /var/lib/crot/ipvps.conf
domain=$(cat /etc/xray/domain)
sudo lsof -t -i tcp:80 -s tcp:listen | sudo xargs -r kill
cd /root/
wget -O acme.sh https://raw.githubusercontent.com/acmesh-official/acme.sh/master/acme.sh
bash acme.sh --install
rm -f acme.sh
cd .acme.sh
echo "starting...., Port 80 will be stopped during the Cert install process"
bash acme.sh --register-account -m givpn11@gmail.com

# Only force reissue when explicitly asked: certv2ray --force.
# Repeated forced requests cause CA rate limits and the acme.sh error
# "retry value is too large".
issue_args=(--issue --standalone -d "${domain}")
if [[ "${1:-}" == "--force" ]]; then
	issue_args+=(--force)
fi
if ! bash acme.sh "${issue_args[@]}"; then
	echo "ERROR: certificate issuance failed for ${domain}." >&2
	echo "If the error says 'retry value is too large', the CA is rate-limiting" >&2
	echo "this domain/IP. Wait for Retry-After, use another domain, or run:" >&2
	echo "  cd /root/.acme.sh && bash acme.sh --issue --standalone -d ${domain} --debug" >&2
	exit 1
fi
bash acme.sh --installcert -d "${domain}" --fullchainpath /etc/xray/xray.crt --keypath /etc/xray/xray.key

