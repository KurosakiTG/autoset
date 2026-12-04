#!/bin/bash
# DNS Tunnel Manager (iodine + SlowDNS switch)
set -u

CYAN='\033[0;36m'
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
NC='\033[0m'

STATE_FILE=/etc/dns-tunnel/active
IODINE_ENV=/etc/iodine/iodine.env

active_mode() { cat "${STATE_FILE}" 2>/dev/null || echo slowdns; }
iodine_installed() { [[ -f /etc/systemd/system/iodined.service ]]; }
iodine_state() { systemctl is-active iodined 2>/dev/null || true; }

have_dns_tunnel() {
	if command -v dns-tunnel >/dev/null 2>&1; then
		return 0
	fi
	if command -v curl >/dev/null 2>&1; then
		curl -fsSL -o /usr/bin/dns-tunnel \
			"https://raw.githubusercontent.com/KurosakiTG/autoset/master/dns/dns-tunnel" || return 1
	else
		wget -qO /usr/bin/dns-tunnel \
			"https://raw.githubusercontent.com/KurosakiTG/autoset/master/dns/dns-tunnel" || return 1
	fi
	chmod +x /usr/bin/dns-tunnel
}

show_header() {
	clear
	local mode istate
	mode="$(active_mode)"
	echo -e "${CYAN}════════════════════════════════════════════════════${NC}"
	echo -e "${CYAN}                DNS TUNNEL MANAGER${NC}"
	echo -e "${CYAN}════════════════════════════════════════════════════${NC}"
	echo ""
	echo -e " Active tunnel : ${GREEN}${mode}${NC}"
	if iodine_installed; then
		istate="$(iodine_state)"
		if [[ "${istate}" == "active" ]]; then
			echo -e " iodined       : ${GREEN}running${NC}"
		else
			echo -e " iodined       : ${RED}${istate:-unknown}${NC}"
		fi
	else
		echo -e " iodined       : ${YELLOW}not installed${NC}"
	fi
	echo ""
	echo -e "${CYAN}[1]${NC} Install / reinstall iodine"
	echo -e "${CYAN}[2]${NC} Activate iodine  (UDP/53 -> 5311)"
	echo -e "${CYAN}[3]${NC} Activate SlowDNS (UDP/53 -> 5300)"
	echo -e "${CYAN}[4]${NC} Disable DNS tunnel (leave UDP/53 untouched)"
	echo -e "${CYAN}[5]${NC} Show client config"
	echo -e "${CYAN}[6]${NC} Uninstall iodine"
	echo -e "${CYAN}[0]${NC} Exit"
	echo ""
}

pause() { read -rp "Press Enter to continue..." _; }

main() {
	local choice
	while true; do
		show_header
		read -rp "Select option: " choice || exit 0
		case "${choice}" in
			1)
				clear
				if command -v install-iodine >/dev/null 2>&1; then
					install-iodine --yes
				else
					echo -e "${RED}install-iodine not found. Run 'updatemenu' first.${NC}"
				fi
				pause
				;;
			2)
				clear
				if ! iodine_installed; then
					echo -e "${RED}iodine is not installed.${NC}"
				elif have_dns_tunnel; then
					dns-tunnel use iodine
				else
					echo -e "${RED}Could not install dns-tunnel.${NC}"
				fi
				pause
				;;
			3)
				clear
				if have_dns_tunnel; then
					dns-tunnel use slowdns
				else
					echo -e "${RED}Could not install dns-tunnel.${NC}"
				fi
				pause
				;;
			4)
				clear
				if have_dns_tunnel; then
					dns-tunnel use off
				else
					echo -e "${RED}Could not install dns-tunnel.${NC}"
				fi
				pause
				;;
			5)
				clear
				if [[ -s "${IODINE_ENV}" ]]; then
					# shellcheck disable=SC1090
					source "${IODINE_ENV}"
					echo -e "${CYAN}Zone      :${NC} ${IODINE_ZONE}"
					echo -e "${CYAN}Password  :${NC} ${IODINE_PASSWORD}"
					echo -e "${CYAN}Server IP :${NC} ${IODINE_TUNNEL_IP}"
					echo ""
					echo "Linux / macOS / OpenWrt client (root):"
					echo "  iodine -f -P ${IODINE_PASSWORD} ${IODINE_ZONE}"
				else
					echo -e "${RED}No iodine configuration found.${NC}"
				fi
				pause
				;;
			6)
				clear
				read -rp "Remove iodine completely? [y/N]: " _rm
				case "${_rm:-n}" in
					y|Y|yes|YES)
						if command -v uninstall-iodine >/dev/null 2>&1; then
							uninstall-iodine
						else
							echo -e "${RED}uninstall-iodine not found. Run 'updatemenu' first.${NC}"
						fi
						;;
					*) echo "Cancelled." ;;
				esac
				pause
				;;
			0|"") exit 0 ;;
			*) ;;
		esac
	done
}

main
