#!/bin/bash
# ==========================================
# Repair SSH-over-WebSocket / SSL wiring on already installed servers.
#
# Working layout:
#   sslh :443 --tls--> stunnel5 :777 --> ws-nontls :8880 --> dropbear :109
#
# Older installs have two problems that break SSH-WS TLS after reboot:
#   * stunnel5 [openssh] pointed back at 127.0.0.1:443 (sslh), creating a
#     routing loop;
#   * a ws-tls service also bound :443 and lost the race with sslh, dying with
#     "Address already in use".
#
# Usage:
#   autoset-wsfix            repair only when a problem is detected
#   autoset-wsfix --force    rewrite the proxy/config and restart services
#   autoset-wsfix --detect   exit 0 when a repair is needed, 1 when clean

BASE="https://raw.githubusercontent.com/kurosakitg/autoset/master"
PROXY="/usr/local/bin/ws-nontls"
PROXY_URL="${BASE}/websocket/websocket.py"
STUNNEL_CONF="/etc/stunnel5/stunnel5.conf"
SSLH_DEFAULT="/etc/default/sslh"
WS_TARGET="127.0.0.1:8880"

FORCE=0
DETECT=0
for arg in "$@"; do
	case "$arg" in
		--force|-f) FORCE=1 ;;
		--detect|-d) DETECT=1 ;;
	esac
done

has_ws_unit() {
	systemctl cat ws-nontls >/dev/null 2>&1
}

# ws-tls ships as a plain unit file (not a symlink), so "systemctl mask" refuses
# to cover it. Treat the file itself as the source of truth and move it aside.
wstls_unit_file() {
	for unit in /etc/systemd/system/ws-tls.service /usr/lib/systemd/system/ws-tls.service /lib/systemd/system/ws-tls.service; do
		if [ -f "${unit}" ]; then
			echo "${unit}"
			return 0
		fi
	done
	return 1
}

sslh_owns_443() {
	[ -f "${SSLH_DEFAULT}" ] && grep -q 'listen 0.0.0.0:443' "${SSLH_DEFAULT}"
}

stunnel_target() {
	[ -f "${STUNNEL_CONF}" ] || return 0
	grep -A2 '^\[openssh\]' "${STUNNEL_CONF}" \
		| sed -n 's/^[[:space:]]*connect[[:space:]]*=[[:space:]]*//p' \
		| head -n 1
}

need=0
reasons=""

if has_ws_unit; then
	if [ ! -f "${PROXY}" ]; then
		need=1
		reasons="${reasons} proxy-missing"
	elif ! grep -q 'RAW(server-first)' "${PROXY}" 2>/dev/null; then
		need=1
		reasons="${reasons} proxy-outdated"
	fi
fi

if [ -f "${STUNNEL_CONF}" ] && has_ws_unit; then
	current_target="$(stunnel_target)"
	if [ -n "${current_target}" ] && [ "${current_target}" != "${WS_TARGET}" ]; then
		need=1
		reasons="${reasons} stunnel-target(${current_target})"
	fi
fi

if wstls_unit_file >/dev/null && sslh_owns_443; then
	need=1
	reasons="${reasons} ws-tls-conflict"
fi

if [ "${DETECT}" -eq 1 ]; then
	if [ "${need}" -eq 1 ]; then
		echo "Repair needed:${reasons}"
		exit 0
	fi
	echo "No repair needed."
	exit 1
fi

if [ "${need}" -eq 0 ] && [ "${FORCE}" -eq 0 ]; then
	echo "WebSocket TLS wiring already OK."
	exit 0
fi

echo "Repairing WebSocket TLS wiring (${reasons:-forced})..."

# 1. Make sure the proxy handles both WebSocket upgrades and raw/server-first
#    SSH tunnels (direct SSL -> SSH).
if has_ws_unit; then
	tmp_proxy="$(mktemp /usr/local/.ws-nontls.XXXXXX)" || exit 1
	if wget -q -O "${tmp_proxy}" "${PROXY_URL}" && [ -s "${tmp_proxy}" ]; then
		sed -i 's/\r$//' "${tmp_proxy}" 2>/dev/null || true
		if python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "${tmp_proxy}" 2>/dev/null \
			&& grep -q 'RAW(server-first)' "${tmp_proxy}" 2>/dev/null; then
			chmod 755 "${tmp_proxy}"
			mv -f "${tmp_proxy}" "${PROXY}"
			systemctl restart ws-nontls >/dev/null 2>&1 || true
		else
			rm -f "${tmp_proxy}"
			echo "  WARNING: downloaded proxy failed validation; keeping the old one."
		fi
	else
		rm -f "${tmp_proxy}"
		echo "  WARNING: could not download the WebSocket proxy; keeping the old one."
	fi
fi

# 2. Point the stunnel [openssh] listener at the WebSocket proxy instead of
#    looping back into sslh on :443.
if [ -f "${STUNNEL_CONF}" ] && has_ws_unit; then
	current_target="$(stunnel_target)"
	if [ -n "${current_target}" ] && [ "${current_target}" != "${WS_TARGET}" ]; then
		cp -a "${STUNNEL_CONF}" "${STUNNEL_CONF}.bak.$(date +%s)"
		awk -v target="${WS_TARGET}" '
			/^\[/ { section = $0 }
			section == "[openssh]" && /^[[:space:]]*connect[[:space:]]*=/ { print "connect = " target; next }
			{ print }
		' "${STUNNEL_CONF}" > "${STUNNEL_CONF}.tmp" && mv -f "${STUNNEL_CONF}.tmp" "${STUNNEL_CONF}"
		systemctl restart stunnel5 >/dev/null 2>&1 || true
	fi
fi

# 3. When sslh owns :443, a ws-tls listener can only conflict with it. Stop it
#    and move its unit file aside so reboot scripts cannot bring it back.
if unit="$(wstls_unit_file)" && sslh_owns_443; then
	systemctl stop ws-tls >/dev/null 2>&1 || true
	systemctl disable ws-tls >/dev/null 2>&1 || true
	mv -f "${unit}" "${unit}.autoset-disabled" 2>/dev/null || true
	systemctl daemon-reload >/dev/null 2>&1 || true
	systemctl restart sslh >/dev/null 2>&1 || true
fi

echo "WebSocket TLS wiring repaired."
exit 0
