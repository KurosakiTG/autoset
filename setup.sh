#!/bin/bash
# cari apa tod
# System
if [ "${EUID}" -ne 0 ]; then
		echo "You need to run this script as root"
		exit 1
fi
if [ "$(systemd-detect-virt)" == "openvz" ]; then
		echo "OpenVZ is not supported"
		exit 1
fi
# Supported OS check (warn only so other releases can still try)
. /etc/os-release
case "${ID} ${VERSION_ID}" in
	debian\ 11|debian\ 12|ubuntu\ 22.04|ubuntu\ 24.04) ;;
	*) echo "Warning: ${PRETTY_NAME} is not in the tested matrix (Debian 11/12, Ubuntu 22.04/24.04)" ;;
esac
# Color
green='\e[32m'
red='\e[31m'
yell='\e[33m'
Red='\e[1;31m'
Green='\e[1;32m'
Blue='\e[1;34m'
Purple='\e[1;35m'
BGreen='\e[1;32m'
NC='\e[0m'
RED='\033[0;31m'
NC='\033[0m'
GREEN='\033[0;32m'
ORANGE='\033[0;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
LIGHT='\033[0;37m'
export DEBIAN_FRONTEND=noninteractive
export SYSTEMD_PAGER=cat
# Link Hosting Kalian Untuk Ssh Vpn
akbarvpn="raw.githubusercontent.com/kurosakitg/autoset/master/ssh"
# Link Hosting Kalian Untuk Sstp
akbarvpnn="raw.githubusercontent.com/kurosakitg/autoset/master/sstp"
# Link Hosting Kalian Untuk Ssr
akbarvpnnn="raw.githubusercontent.com/kurosakitg/autoset/master/ssr"
# Link Hosting Kalian Untuk Shadowsocks
akbarvpnnnn="raw.githubusercontent.com/kurosakitg/autoset/master/shadowsocks"
# Link Hosting Kalian Untuk Wireguard
akbarvpnnnnn="raw.githubusercontent.com/kurosakitg/autoset/master/wireguard"
# Link Hosting Kalian Untuk Xray
akbarvpnnnnnn="raw.githubusercontent.com/kurosakitg/autoset/master/xray"
# Link Hosting Kalian Untuk Ipsec
akbarvpnnnnnnn="raw.githubusercontent.com/kurosakitg/autoset/master/ipsec"
# Link Hosting Kalian Untuk Backup
akbarvpnnnnnnnn="raw.githubusercontent.com/kurosakitg/autoset/master/backup"
# Link Hosting Kalian Untuk Websocket
akbarvpnnnnnnnnn="raw.githubusercontent.com/kurosakitg/autoset/master/websocket"
# Link Hosting Kalian Untuk Ohp
akbarvpnnnnnnnnnn="raw.githubusercontent.com/kurosakitg/autoset/master/ohp"

AUTOSET_BASE="https://raw.githubusercontent.com/KurosakiTG/autoset/master"
INSTALL_STATUS=0

# Complete list of commands installed into /usr/bin by the individual
# installers and menus. Installing them here guarantees that menu, setmenu,
# addhost, certv2ray, etc. exist even if one installer exits early.
COMMAND_MANIFEST="$(cat <<'EOF'
badvpn-udpgw ssh/badvpn-udpgw64
addhost ssh/addhost.sh
slhost ssh/slhost.sh
setdomain ssh/setdomain.sh
about ssh/about.sh
limitspeed ssh/limitspeed.sh
menu update/menu.sh
addssh ssh/addssh.sh
trialssh ssh/trialssh.sh
delssh ssh/delssh.sh
member ssh/member.sh
delexp ssh/delexp.sh
cekssh ssh/cekssh.sh
restart ssh/restart.sh
speedtest ssh/speedtest_cli.py
info ssh/info.sh
ram ssh/ram.sh
renewssh ssh/renewssh.sh
autokill ssh/autokill.sh
ceklim ssh/ceklim.sh
tendang ssh/tendang.sh
clearlog ssh/clearlog.sh
changeport ssh/changeport.sh
portovpn ssh/portovpn.sh
portwg ssh/portwg.sh
porttrojan ssh/porttrojan.sh
portsstp ssh/portsstp.sh
portsquid ssh/portsquid.sh
portvlm ssh/portvlm.sh
xp ssh/xp.sh
swapkvm ssh/swapkvm.sh
addvmess xray/addv2ray.sh
addvless xray/addvless.sh
addtrojan xray/addtrojan.sh
addgrpc xray/addgrpc.sh
cekgrpc xray/cekgrpc.sh
delgrpc xray/delgrpc.sh
renewgrpc xray/renewgrpc.sh
delvmess xray/delv2ray.sh
delvless xray/delvless.sh
deltrojan xray/deltrojan.sh
cekvmess xray/cekv2ray.sh
cekvless xray/cekvless.sh
cektrojan xray/cektrojan.sh
renewvmess xray/renewv2ray.sh
renewvless xray/renewvless.sh
renewtrojan xray/renewtrojan.sh
certv2ray xray/certv2ray.sh
addtrgo trojango/addtrgo.sh
deltrgo trojango/deltrgo.sh
renewtrgo trojango/renewtrgo.sh
cektrgo trojango/cektrgo.sh
portsshnontls websocket/portsshnontls.sh
portsshws websocket/portsshws.sh
ipsaya update/ipsaya.sh
sshovpnmenu update/sshovpn.sh
l2tpmenu update/l2tpmenu.sh
pptpmenu update/pptpmenu.sh
sstpmenu update/sstpmenu.sh
wgmenu update/wgmenu.sh
ssmenu update/ssmenu.sh
ssrmenu update/ssrmenu.sh
vmessmenu update/vmessmenu.sh
vlessmenu update/vlessmenu.sh
grpcmenu update/grpcmenu.sh
grpcupdate update/grpcupdate.sh
trmenu update/trmenu.sh
trgomenu update/trgomenu.sh
setmenu update/setmenu.sh
autoreboot update/autoreboot.sh
slowdnsmenu update/slowdnsmenu.sh
running update/running.sh
updatemenu update/updatemenu.sh
sl-fix sslh-fix/sl-fix
sslh-fix-reboot sslh-fix/sslh-fix-reboot.sh
m-tcp update/m-tcp.sh
m-dns update/m-dns.sh
install-sldns SLDNS/install-sldns
xray-grpc grpc/xray-grpc.sh
addwg wireguard/addwg.sh
delwg wireguard/delwg.sh
renewwg wireguard/renewwg.sh
addsstp sstp/addsstp.sh
delsstp sstp/delsstp.sh
ceksstp sstp/ceksstp.sh
renewsstp sstp/renewsstp.sh
ssr ssr/ssrmu.sh
addssr ssr/addssr.sh
delssr ssr/delssr.sh
renewssr ssr/renewssr.sh
addss shadowsocks/addss.sh
delss shadowsocks/delss.sh
cekss shadowsocks/cekss.sh
renewss shadowsocks/renewss.sh
addl2tp ipsec/addl2tp.sh
dell2tp ipsec/dell2tp.sh
addpptp ipsec/addpptp.sh
delpptp ipsec/delpptp.sh
renewpptp ipsec/renewpptp.sh
renewl2tp ipsec/renewl2tp.sh
EOF
)"

log_line() {
	echo "$*" | tee -a /root/log-install.txt
}

fetch_file() {
	local url="$1"
	local dest="$2"
	wget -q --tries=3 -O "${dest}" "${url}"
}

run_installer() {
	local name="$1"
	local label="$2"
	local url="$3"
	local dest="/root/${name}"
	local rc=0

	log_line ""
	log_line ">>> ${label}"
	if ! fetch_file "${url}" "${dest}"; then
		log_line "ERROR: failed to download ${label}"
		INSTALL_STATUS=1
		return 1
	fi
	chmod +x "${dest}"

	if bash "${dest}"; then
		log_line "<<< ${label}: done"
	else
		rc=$?
		log_line "ERROR: ${label} failed with exit code ${rc}"
		INSTALL_STATUS=1
		return "${rc}"
	fi
}

install_all_commands() {
	local failed=0
	local cmd
	local path

	log_line ""
	log_line ">>> Installing menu and management commands into /usr/bin"
	while read -r cmd path; do
		[[ -z "${cmd}" || "${cmd}" == \#* ]] && continue
		if fetch_file "${AUTOSET_BASE}/${path}" "/usr/bin/${cmd}" && chmod +x "/usr/bin/${cmd}"; then
			log_line "  installed ${cmd}"
		else
			log_line "  ERROR: failed to install ${cmd} from ${path}"
			failed=1
		fi
	done <<< "${COMMAND_MANIFEST}"

	if [[ "${failed}" -ne 0 ]]; then
		INSTALL_STATUS=1
	fi
	return "${failed}"
}

cd /root

# Getting
echo -e ""
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m${NC}"
echo -e "\E[44;1;39m          ⇱ SCRIPT BY KurosakiTG ⇲          \E[0m"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m${NC}"
echo -e ""
apt-get -o Acquire::Languages=none update -y >/dev/null 2>&1
date +%s > /root/.autoset-apt-updated
apt-get -o Acquire::Languages=none install -y --no-install-recommends git curl wget ca-certificates python3 python3-pip python-is-python3 >/dev/null 2>&1
sleep 1
MYIP=$(wget -qO- ipv4.icanhazip.com);
echo "Checking VPS"
IZIN=$(wget -qO- ipinfo.io/ip);
rm -f setup.sh
rm -f /etc/xray/domain
clear
if [ -f "/etc/xray/domain" ]; then
echo "Script Already Installed"
exit 0
fi
mkdir /var/lib/crot;
echo "IP=" >> /var/lib/crot/ipvps.conf

log_line ">>> Running installers sequentially; setup.sh will wait for each one."
run_installer "setdomain.sh" "Domain setup (manual DNS)" "${AUTOSET_BASE}/ssh/setdomain.sh"
run_installer "ins-xray.sh" "Xray" "${AUTOSET_BASE}/xray/ins-xray.sh"
run_installer "ssh-vpn.sh" "SSH/OpenVPN" "${AUTOSET_BASE}/ssh/ssh-vpn.sh"
run_installer "sstp.sh" "SSTP" "${AUTOSET_BASE}/sstp/sstp.sh"
run_installer "ssr.sh" "Shadowsocks-R" "${AUTOSET_BASE}/ssr/ssr.sh"
run_installer "sodosok.sh" "Shadowsocks" "${AUTOSET_BASE}/shadowsocks/sodosok.sh"
run_installer "wg.sh" "WireGuard" "${AUTOSET_BASE}/wireguard/wg.sh"
run_installer "ipsec.sh" "L2TP/IPsec" "${AUTOSET_BASE}/ipsec/ipsec.sh"
run_installer "edu.sh" "WebSocket" "${AUTOSET_BASE}/websocket/edu.sh"
run_installer "ohp.sh" "OHP" "${AUTOSET_BASE}/ohp/ohp.sh"
run_installer "install-sldns" "SlowDNS" "${AUTOSET_BASE}/SLDNS/install-sldns"

# Informasi IP Saya dan Semua Port TCP UDP
# run_installer "ipsaya.sh" "IP info" "${AUTOSET_BASE}/update/ipsaya.sh"
#
# install xray sl-grpc
# run_installer "sl-grpc.sh" "Xray SlowDNS gRPC" "${AUTOSET_BASE}/grpc/sl-grpc.sh"
# install xray grpc
# run_installer "xray-grpc.sh" "Xray gRPC" "${AUTOSET_BASE}/grpc/xray-grpc.sh"
# install shadowsocks plugin
# run_installer "install-ss-plugin.sh" "Shadowsocks plugin" "${AUTOSET_BASE}/shadowsocks-plugin/install-ss-plugin.sh"

install_all_commands

# Install the default scheduled reboot only on first setup. The Settings menu
# can change or disable it later without the next update re-enabling it.
if [ -x /usr/bin/autoreboot ]; then
	/usr/bin/autoreboot --default >>/root/log-install.txt 2>&1 || true
else
	log_line "WARNING: autoreboot command was not installed"
fi

if [[ "${INSTALL_STATUS}" -ne 0 ]]; then
	log_line ""
	log_line "WARNING: one or more installers or command downloads failed."
	log_line "The menu commands were still installed where possible. Check /root/log-install.txt."
fi

rm -f /root/ssh-vpn.sh
rm -f /root/sstp.sh
rm -f /root/wg.sh
rm -f /root/ss.sh
rm -f /root/sodosok.sh
rm -f /root/ssr.sh
rm -f /root/ins-xray.sh
rm -f /root/ipsec.sh
rm -f /root/set-br.sh
rm -f /root/edu.sh
rm -f /root/ohp.sh
rm -f /root/install
rm -f /root/sl-grpc.sh
rm -f /root/install-sldns
rm -f /root/install-ss-plugin.sh
# Removed the broken autosett.service block: ssh/set.sh does not exist in this
# repository, so the old code wrote a 404 page to /etc/set.sh and created a
# service that failed on every boot.
history -c
echo "1.2" > /home/ver
echo " "
echo "============================================================================"
echo "      ___                                    ___         ___          "  | tee -a log-install.txt
echo "     /  /\        ___           ___         /  /\       /__/\         "  | tee -a log-install.txt
echo "    /  /:/_      /  /\         /__/\       /  /::\      \  \:\        "  | tee -a log-install.txt
echo "   /  /:/ /\    /  /:/         \  \:\     /  /:/\:\      \  \:\       "  | tee -a log-install.txt
echo "  /  /:/_/::\  /__/::\          \  \:\   /  /:/~/:/  _____\__\:\      "  | tee -a log-install.txt
echo " /__/:/__\/\:\ \__\/\:\__   ___  \__\:\ /__/:/ /:/  /__/::::::::\     "  | tee -a log-install.txt
echo " \  \:\ /~~/:/    \  \:\/\ /__/\ |  |:| \  \:\/:/   \  \:\~~\~~\/     "  | tee -a log-install.txt
echo "  \  \:\  /:/      \__\::/ \  \:\|  |:|  \  \::/     \  \:\  ~~~      "  | tee -a log-install.txt
echo "   \  \:\/:/       /__/:/   \  \:\__|:|   \  \:\      \  \:\          "  | tee -a log-install.txt
echo "    \  \::/        \__\/     \__\::::/     \  \:\      \  \:\         "  | tee -a log-install.txt
echo "     \__\/                       ~~~~       \__\/       \__\/         "  | tee -a log-install.txt
echo "============================================================================"
echo ""
echo "Installation has been completed!!"
echo "============================================================================" | tee -a log-install.txt
echo "" | tee -a log-install.txt
echo "----------------------------------------------------------------------------" | tee -a log-install.txt
echo ""  | tee -a log-install.txt
echo "   >>> Service & Port"  | tee -a log-install.txt
echo "   - SlowDNS SSH             : ALL Port SSH"  | tee -a log-install.txt
echo "   - OpenSSH                 : 22"  | tee -a log-install.txt
echo "   - OpenVPN                 : TCP 1194, UDP 2200, SSL 990"  | tee -a log-install.txt
echo "   - Stunnel5                : 443, 445"  | tee -a log-install.txt
echo "   - Dropbear                : 443, 109, 143"  | tee -a log-install.txt
echo "   - SSH Websocket TLS       : 443"  | tee -a log-install.txt
echo "   - SSH Websocket HTTP      : 8880"  | tee -a log-install.txt
echo "   - Websocket OpenVPN       : 2086"  | tee -a log-install.txt
echo "   - Squid Proxy             : 3128, 8080"  | tee -a log-install.txt
echo "   - Badvpn                  : 7100, 7200, 7300"  | tee -a log-install.txt
echo "   - Nginx                   : 89"  | tee -a log-install.txt
echo "   - Wireguard               : 7070"  | tee -a log-install.txt
echo "   - L2TP/IPSEC VPN          : 1701"  | tee -a log-install.txt
echo "   - PPTP VPN                : 1732"  | tee -a log-install.txt
echo "   - SSTP VPN                : 444"  | tee -a log-install.txt
echo "   - Shadowsocks-R           : 1443-1543"  | tee -a log-install.txt
echo "   - SS-OBFS TLS             : 2443-2543"  | tee -a log-install.txt
echo "   - SS-OBFS HTTP            : 3443-3543"  | tee -a log-install.txt
echo "   - XRAYS Vmess TLS         : 8443"  | tee -a log-install.txt
echo "   - XRAYS Vmess None TLS    : 80"  | tee -a log-install.txt
echo "   - XRAYS Vless TLS         : 8443"  | tee -a log-install.txt
echo "   - XRAYS Vless None TLS    : 80"  | tee -a log-install.txt
echo "   - XRAYS Trojan            : 2083"  | tee -a log-install.txt
echo "   - XRAYS VMESS GRPC        : 1180"  | tee -a log-install.txt
echo "   - XRAYS VLESS GRPC        : 2280"  | tee -a log-install.txt
echo "   - OHP SSH                 : 8181"  | tee -a log-install.txt
echo "   - OHP Dropbear            : 8282"  | tee -a log-install.txt
echo "   - OHP OpenVPN             : 8383"  | tee -a log-install.txt
echo "   - TrojanGo                : 2087"  | tee -a log-install.txt
echo ""  | tee -a log-install.txt
echo "   >>> Server Information & Other Features"  | tee -a log-install.txt
echo "   - Timezone                : Asia/Jakarta (GMT +7)"  | tee -a log-install.txt
echo "   - Fail2Ban                : [ON]"  | tee -a log-install.txt
echo "   - Dflate                  : [ON]"  | tee -a log-install.txt
echo "   - IPtables                : [ON]"  | tee -a log-install.txt
echo "   - Auto-Reboot             : [Configurable]"  | tee -a log-install.txt
echo "   - IPv6                    : [OFF]"  | tee -a log-install.txt
echo "   - Default Auto-Reboot     : 05:00 GMT +7 (menu > Settings > Auto Reboot)" | tee -a log-install.txt
echo "   - Autobackup Data" | tee -a log-install.txt
echo "   - Restore Data" | tee -a log-install.txt
echo "   - Auto Delete Expired Account" | tee -a log-install.txt
echo "   - Full Orders For Various Services" | tee -a log-install.txt
echo "   - White Label" | tee -a log-install.txt
echo "   - Installation Log --> /root/log-install.txt"  | tee -a log-install.txt
echo "----------------------------------------------------------------------------" | tee -a log-install.txt
echo "   -                Telegram : t.me/neonshield" | tee -a log-install.txt
echo ""
echo -e "${BGreen}Installation complete.${NC}"
echo "Reboot the VPS to finish applying all changes."
echo "Scheduled auto-reboot can be changed from: menu > Settings > Auto Reboot (option 12)"
rm -f setup.sh
echo "Press N within 20 seconds to skip the post-install reboot."
if read -r -t 20 -p "Reboot now? [Y/n]: " REBOOT_NOW; then
	:
else
	echo ""
fi
REBOOT_NOW="${REBOOT_NOW:-Y}"
case "${REBOOT_NOW}" in
	[Nn]*) echo "Reboot skipped. Run 'reboot' when ready." ;;
	*) reboot ;;
esac
