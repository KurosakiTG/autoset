#!/bin/bash
# ==========================================
# Remove services that are no longer part of the script.
#
# Usage:
#   autoset-cleanup --detect   Report whether anything is still installed.
#   autoset-cleanup --yes      Remove without asking (used by the updater).
#   autoset-cleanup            Show what will be removed and ask first.
#
# This removes L2TP, PPTP, SSTP, WireGuard, Shadowsocks, ShadowsocksR,
# Xray gRPC, Squid and OHP. SlowDNS and the Xray VMess/VLESS/Trojan services
# are left untouched.

BIN="/usr/bin"
UNITS="xl2tpd ipsec pptpd accel-ppp squid ssrmu wg-quick@wg0 \
ssh-ohp dropbear-ohp openvpn-ohp \
vmess-grpc vless-grpc sl-vmess-grpc sl-vless-grpc fb-vmess-grpc fb-vless-grpc"

CMDS="l2tpmenu pptpmenu sstpmenu wgmenu ssmenu ssrmenu grpcmenu grpcupdate \
xray-grpc addwg delwg renewwg addsstp delsstp ceksstp renewsstp \
ssr addssr delssr renewssr addss delss cekss renewss \
addl2tp dell2tp addpptp delpptp renewpptp renewl2tp \
portwg portsstp portsquid addgrpc cekgrpc delgrpc renewgrpc"

PATHS="/etc/wireguard /etc/ipsec.conf /etc/ipsec.d /etc/xl2tpd \
/etc/pptpd.conf /etc/ppp/options.xl2tpd /etc/ppp/options.pptpd \
/etc/accel-ppp.conf /home/sstp /opt/accel-ppp-code \
/etc/shadowsocks-libev /etc/shadowsocks-libev.json \
/usr/local/shadowsocksr /usr/local/bin/ohpserver"

FILES="/etc/xray/vmessgrpc.json /etc/xray/vlessgrpc.json \
/etc/xray/sl-vmessgrpc.json /etc/xray/sl-vlessgrpc.json"

# Ports opened by the removed services.
TCP_PORTS="3128 8080 7070 1701 1723 444 8488 1180 2280 3380 4480 8181 8282 8383"
UDP_PORTS="3128 8080 7070 1701 1723 444 8488 1180 2280 3380 4480 8181 8282 8383"

PACKAGES="xl2tpd pptpd strongswan squid shadowsocks-libev simple-obfs \
wireguard-tools accel-ppp"

UNIT_FILES="/etc/systemd/system/vmess-grpc.service \
/etc/systemd/system/vless-grpc.service \
/etc/systemd/system/sl-vmess-grpc.service \
/etc/systemd/system/sl-vless-grpc.service \
/etc/systemd/system/fb-vmess-grpc.service \
/etc/systemd/system/fb-vless-grpc.service \
/etc/systemd/system/ssh-ohp.service \
/etc/systemd/system/dropbear-ohp.service \
/etc/systemd/system/openvpn-ohp.service"

info() { echo "  $*"; }

ss_units() {
	systemctl list-unit-files 'shadowsocks-libev*' --no-legend 2>/dev/null |
		awk '{print $1}'
}

detect() {
	local u c p f
	for u in ${UNITS}; do
		if systemctl cat "${u}" >/dev/null 2>&1; then
			return 0
		fi
	done
	if [ -n "$(ss_units)" ]; then
		return 0
	fi
	for p in ${PATHS} ${FILES} ${UNIT_FILES} /etc/init.d/ssrmu; do
		[ -e "${p}" ] && return 0
	done
	for c in ${CMDS}; do
		[ -e "${BIN}/${c}" ] && return 0
	done
	if crontab -l 2>/dev/null | grep -q 'ssrmu\.sh'; then
		return 0
	fi
	return 1
}

remove_units() {
	local u
	for u in ${UNITS}; do
		systemctl stop "${u}" >/dev/null 2>&1 || true
		systemctl disable "${u}" >/dev/null 2>&1 || true
	done
	for u in $(ss_units); do
		systemctl stop "${u}" >/dev/null 2>&1 || true
		systemctl disable "${u}" >/dev/null 2>&1 || true
	done

	if [ -x /etc/init.d/ssrmu ]; then
		/etc/init.d/ssrmu stop >/dev/null 2>&1 || true
		update-rc.d -f ssrmu remove >/dev/null 2>&1 || true
		rm -f /etc/init.d/ssrmu
	fi

	for u in ${UNIT_FILES}; do
		rm -f "${u}"
	done
	systemctl daemon-reload >/dev/null 2>&1 || true
	systemctl reset-failed >/dev/null 2>&1 || true
	info "services stopped and disabled"
}

remove_paths() {
	local p
	for p in ${PATHS} ${FILES}; do
		if [ -e "${p}" ]; then
			rm -rf "${p}"
			info "removed ${p}"
		fi
	done
}

remove_commands() {
	local c
	for c in ${CMDS}; do
		if [ -e "${BIN}/${c}" ]; then
			rm -f "${BIN}/${c}"
			info "removed command ${c}"
		fi
	done
}

remove_cron() {
	if crontab -l 2>/dev/null | grep -q 'ssrmu\.sh'; then
		crontab -l 2>/dev/null | grep -v 'ssrmu\.sh' | crontab -
		info "removed ShadowsocksR cron job"
	fi
}

purge_packages() {
	local p list=""
	for p in ${PACKAGES}; do
		if dpkg-query -W -f='${Status}' "${p}" 2>/dev/null | grep -q 'install ok installed'; then
			list="${list} ${p}"
		fi
	done
	if [ -n "${list}" ]; then
		export DEBIAN_FRONTEND=noninteractive
		# shellcheck disable=SC2086
		apt-get purge -y ${list} >/dev/null 2>&1 || true
		info "purged:${list}"
	fi
}

remove_firewall_rules() {
	local port spec
	command -v iptables >/dev/null 2>&1 || return 0

	for port in ${TCP_PORTS}; do
		spec="-p tcp --dport ${port} -j ACCEPT"
		# shellcheck disable=SC2086
		while iptables -C INPUT ${spec} >/dev/null 2>&1; do
			# shellcheck disable=SC2086
			iptables -D INPUT ${spec} >/dev/null 2>&1 || break
		done
	done
	for port in ${UDP_PORTS}; do
		spec="-p udp --dport ${port} -j ACCEPT"
		if iptables -C INPUT ${spec} >/dev/null 2>&1; then
			# shellcheck disable=SC2086
			while iptables -D INPUT ${spec} >/dev/null 2>&1; do :; done
		fi
	done

	# Shadowsocks used a port range rule.
	while iptables -C INPUT -p tcp --dport 2443:3543 -j ACCEPT >/dev/null 2>&1; do
		iptables -D INPUT -p tcp --dport 2443:3543 -j ACCEPT >/dev/null 2>&1 || break
	done
	while iptables -C INPUT -p udp --dport 2443:3543 -j ACCEPT >/dev/null 2>&1; do
		iptables -D INPUT -p udp --dport 2443:3543 -j ACCEPT >/dev/null 2>&1 || break
	done

	if command -v netfilter-persistent >/dev/null 2>&1; then
		netfilter-persistent save >/dev/null 2>&1 || true
	elif command -v iptables-save >/dev/null 2>&1; then
		iptables-save > /etc/iptables.up.rules 2>/dev/null || true
	fi
	info "firewall rules cleaned"
}

if ! command -v systemctl >/dev/null 2>&1; then
	echo "systemctl not found; this cleanup only supports systemd hosts."
	exit 1
fi

case "$1" in
	--detect)
		detect
		exit $?
		;;
	--yes)
		;;
	*)
		if ! detect; then
			echo "Nothing to remove. Discontinued services are not installed."
			exit 0
		fi
		echo "This will remove:"
		echo "  L2TP, PPTP, SSTP, WireGuard, Shadowsocks, ShadowsocksR,"
		echo "  Xray gRPC, Squid and OHP (packages, services, configs, commands)."
		echo "SlowDNS and Xray VMess/VLESS/Trojan are kept."
		echo ""
		read -r -p "Continue? [y/N]: " answer
		case "${answer}" in
			[Yy]*) ;;
			*) echo "Cancelled."; exit 0 ;;
		esac
		;;
esac

echo "Removing discontinued services..."
remove_units
remove_paths
remove_commands
remove_cron
purge_packages
remove_firewall_rules

echo ""
echo "Done. Remaining services are unchanged."
