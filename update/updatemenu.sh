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
menu update/menu.sh
ipsaya update/ipsaya.sh
sl-fix sslh-fix/sl-fix
sshovpnmenu update/sshovpn.sh
l2tpmenu update/l2tpmenu.sh
pptpmenu update/pptpmenu.sh
sstpmenu update/sstpmenu.sh
wgmenu update/wgmenu.sh
ssmenu update/ssmenu.sh
ssrmenu update/ssrmenu.sh
vmessmenu update/vmessmenu.sh
vlessmenu update/vlessmenu.sh
xray-grpc grpc/xray-grpc.sh
grpcmenu update/grpcmenu.sh
grpcupdate update/grpcupdate.sh
trmenu update/trmenu.sh
trgomenu update/trgomenu.sh
setmenu update/setmenu.sh
autoreboot update/autoreboot.sh
slowdnsmenu update/slowdnsmenu.sh
running update/running.sh
updatemenu update/updatemenu.sh
slhost ssh/slhost.sh
setdomain ssh/setdomain.sh
EOF
)"

failed=0

echo -e "${y}Downloading updates...${wh}"
while read -r name path; do
	[ -z "${name}" ] && continue

	if ! wget -q -O "${TMP_DIR}/${name}" "${BASE}/${path}"; then
		echo "  ERROR: failed to download ${path}"
		failed=1
		continue
	fi

	if [ ! -s "${TMP_DIR}/${name}" ]; then
		echo "  ERROR: downloaded ${path} is empty"
		failed=1
		continue
	fi

	if ! bash -n "${TMP_DIR}/${name}" >/dev/null 2>&1; then
		echo "  ERROR: ${path} contains a shell syntax error"
		failed=1
		continue
	fi
done <<< "${COMMANDS}"

if [ "${failed}" -ne 0 ]; then
	echo ""
	echo "Update aborted. Existing commands were left unchanged."
	exit 1
fi

echo -e "${y}Installing updates...${wh}"
while read -r name path; do
	[ -z "${name}" ] && continue

	if ! chmod 755 "${TMP_DIR}/${name}" || ! mv -f "${TMP_DIR}/${name}" "${BIN}/${name}"; then
		echo "  ERROR: failed to install ${name}"
		failed=1
	fi
done <<< "${COMMANDS}"

if [ "${failed}" -ne 0 ]; then
	echo ""
	echo "Update finished with errors. Some commands may not have been replaced."
	exit 1
fi

clear
echo -e "${y}                   Update success..${wh}"
sleep 2
cd /root 2>/dev/null || cd / 2>/dev/null || true

if [ ! -x "${BIN}/menu" ]; then
	echo "menu was not installed correctly."
	exit 1
fi

rm -rf "${TMP_DIR}"
trap - EXIT
exec "${BIN}/menu"
