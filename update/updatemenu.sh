#!/bin/bash
# ==========================================
# Safe menu updater.
#
# Download every command into a temporary directory on the same filesystem
# as /usr/bin, validate it, then rename it into place. This avoids truncating
# the running updatemenu script and keeps the old commands working if a
# download fails.

BASE="https://raw.githubusercontent.com/kurosakitg/autoset/master"
BIN="/usr/bin"
y="\033[0;1;37m"
wh="\033[0m"

if ! command -v wget >/dev/null 2>&1; then
	echo "wget is required to update the menu."
	exit 1
fi

TMP_DIR="$(mktemp -d "${BIN}/.autoset-update.XXXXXX")" || {
	echo "Could not create a temporary directory in ${BIN}."
	exit 1
}
trap 'rm -rf "${TMP_DIR}"' EXIT

COMMANDS="$(cat <<'EOF'
install-sldns SLDNS/install-sldns
restart ssh/restart.sh
m-tcp update/m-tcp.sh
m-dns update/m-dns.sh
addssh ssh/addssh.sh
trialssh ssh/trialssh.sh
menu update/menu.sh
ipsaya update/ipsaya.sh
sl-fix sslh-fix/sl-fix
sshovpnmenu update/sshovpn.sh
vmessmenu update/vmessmenu.sh
vlessmenu update/vlessmenu.sh
trmenu update/trmenu.sh
trgomenu update/trgomenu.sh
setmenu update/setmenu.sh
autoreboot update/autoreboot.sh
slowdnsmenu update/slowdnsmenu.sh
running update/running.sh
updatemenu update/updatemenu.sh
autoset-cleanup update/cleanup-services.sh
autoset-wsfix update/ws-repair.sh
sslh-fix-reboot sslh-fix/sslh-fix-reboot.sh
certv2ray xray/certv2ray.sh
portvlm ssh/portvlm.sh
slhost ssh/slhost.sh
setdomain ssh/setdomain.sh
EOF
)"

warnings=0

echo -e "${y}Downloading updates...${wh}"
while read -r name path; do
	[ -z "${name}" ] && continue

	if ! wget -q -O "${TMP_DIR}/${name}" "${BASE}/${path}"; then
		echo "  ERROR: failed to download ${path} (keeping the old command)"
		rm -f "${TMP_DIR}/${name}"
		warnings=1
		continue
	fi

	# Some editors save shell scripts with CRLF endings, which Bash rejects.
	sed -i 's/\r$//' "${TMP_DIR}/${name}" 2>/dev/null || true

	if [ ! -s "${TMP_DIR}/${name}" ]; then
		echo "  ERROR: downloaded ${path} is empty (keeping the old command)"
		rm -f "${TMP_DIR}/${name}"
		warnings=1
		continue
	fi

	if ! bash -n "${TMP_DIR}/${name}" >/dev/null 2>&1; then
		echo "  ERROR: ${path} contains a shell syntax error (keeping the old command)"
		rm -f "${TMP_DIR}/${name}"
		warnings=1
		continue
	fi
done <<< "${COMMANDS}"

echo -e "${y}Installing updates...${wh}"
while read -r name path; do
	[ -z "${name}" ] && continue
	[ -f "${TMP_DIR}/${name}" ] || continue

	if ! chmod 755 "${TMP_DIR}/${name}" || ! mv -f "${TMP_DIR}/${name}" "${BIN}/${name}"; then
		echo "  ERROR: failed to install ${name} (keeping the old command)"
		warnings=1
	fi
done <<< "${COMMANDS}"

# If menu exists but lost its execute bit, repair that before trying to run it.
if [ -s "${BIN}/menu" ] && [ ! -x "${BIN}/menu" ]; then
	chmod 755 "${BIN}/menu" 2>/dev/null || true
fi

if [ ! -x "${BIN}/menu" ]; then
	echo ""
	echo "Update failed: ${BIN}/menu is missing or not executable."
	exit 1
fi

# This release dropped several services. Offer to uninstall the ones that are
# already present on this server.
if [ -x "${BIN}/autoset-cleanup" ] && "${BIN}/autoset-cleanup" --detect >/dev/null 2>&1; then
	echo ""
	echo "This update no longer includes: L2TP, PPTP, SSTP, WireGuard,"
	echo "Shadowsocks, ShadowsocksR, Xray gRPC, Squid and OHP."
	if [ -t 0 ]; then
		read -r -p "Remove the installed ones now? [Y/n]: " REMOVE_OLD
	else
		REMOVE_OLD="n"
	fi
	case "${REMOVE_OLD}" in
		[Nn]*)
			echo "Old services kept. Run 'autoset-cleanup' later to remove them."
			;;
		*)
			"${BIN}/autoset-cleanup" --yes || true
			;;
	esac
fi

if [ "${warnings}" -ne 0 ]; then
	echo ""
	echo "Update finished with warnings. Some old commands were kept."
	sleep 3
fi

clear
echo -e "${y}                   Update success..${wh}"
sleep 2
cd /root 2>/dev/null || cd / 2>/dev/null || true

rm -rf "${TMP_DIR}"
trap - EXIT
exec "${BIN}/menu"
