#!/bin/bash
# Auto reboot schedule manager for autoset.
# The schedule lives in /etc/cron.d/autoreboot and is safe to manage here.

CRON_FILE="/etc/cron.d/autoreboot"
LEGACY_RE='clearlog[[:space:]]*&&[[:space:]]*(/sbin/|/usr/sbin/)?reboot'

green='\033[0;32m'
red='\033[0;31m'
yellow='\033[0;33m'
cyan='\033[0;36m'
nc='\033[0m'

require_root() {
	if [ "$(id -u)" -ne 0 ]; then
		echo "This command must be run as root."
		exit 1
	fi
}

restart_cron() {
	systemctl enable cron >/dev/null 2>&1 || true
	systemctl restart cron >/dev/null 2>&1 || service cron restart >/dev/null 2>&1 || true
}

normalize_time() {
	local raw="$1"
	local hour minute

	raw="${raw//[[:space:]]/}"
	raw="${raw//./:}"

	if [[ "${raw}" =~ ^([0-9]{1,2})$ ]]; then
		hour="${BASH_REMATCH[1]}"
		minute="0"
	elif [[ "${raw}" =~ ^([0-9]{1,2}):([0-9]{1,2})$ ]]; then
		hour="${BASH_REMATCH[1]}"
		minute="${BASH_REMATCH[2]}"
	else
		return 1
	fi

	hour=$((10#${hour}))
	minute=$((10#${minute}))

	if (( hour < 0 || hour > 23 || minute < 0 || minute > 59 )); then
		return 1
	fi

	printf '%02d:%02d' "${hour}" "${minute}"
}

get_schedule() {
	[ -f "${CRON_FILE}" ] || return 0
	awk '
		$1 ~ /^[0-9]+$/ && $2 ~ /^[0-9]+$/ && $0 ~ /reboot/ {
			printf "%s%02d:%02d", sep, $2, $1
			sep = ", "
		}
	' "${CRON_FILE}"
}

has_legacy() {
	grep -qE "${LEGACY_RE}" /etc/crontab /etc/cron.d/* 2>/dev/null
}

remove_legacy() {
	local file
	if [ -f /etc/crontab ]; then
		sed -i -E "\#${LEGACY_RE}#d" /etc/crontab
	fi
	for file in /etc/cron.d/*; do
		[ -f "${file}" ] || continue
		[ "${file}" = "${CRON_FILE}" ] && continue
		sed -i -E "\#${LEGACY_RE}#d" "${file}"
	done
}

write_schedule() {
	local input="$1"
	local item normalized
	local -a items=()
	local -a times=()
	local -A seen=()

	input="${input//,/ }"
	read -ra items <<< "${input}"
	for item in "${items[@]}"; do
		normalized="$(normalize_time "${item}")" || return 1
		if [ -z "${seen[${normalized}]:-}" ]; then
			seen[${normalized}]=1
			times+=("${normalized}")
		fi
	done

	[ "${#times[@]}" -gt 0 ] || return 1
	mapfile -t times < <(printf '%s\n' "${times[@]}" | sort -u)

	mkdir -p /etc/cron.d || return 1
	{
		echo "# Managed by autoset. Use the 'autoreboot' menu to change this."
		echo "SHELL=/bin/sh"
		echo "PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin"
		for item in "${times[@]}"; do
			echo "$((10#${item##*:})) $((10#${item%%:*})) * * * root /usr/bin/clearlog >/dev/null 2>&1; /sbin/reboot"
		done
	} > "${CRON_FILE}" || return 1

	chmod 644 "${CRON_FILE}"
	chown root:root "${CRON_FILE}" 2>/dev/null || true
	restart_cron
}

show_status() {
	local schedule
	schedule="$(get_schedule)"
	if [ -n "${schedule}" ]; then
		echo -e "  Current schedule : ${green}${schedule}${nc} (server time)"
	else
		echo -e "  Current schedule : ${red}Disabled${nc}"
	fi
	if has_legacy; then
		echo -e "  Legacy jobs      : ${yellow}detected${nc} (option 3 removes them)"
	fi
}

interactive_menu() {
	while true; do
		clear
		echo -e "${cyan}============================================================${nc}"
		echo -e "${cyan}                 AUTO REBOOT SETTINGS${nc}"
		echo -e "${cyan}============================================================${nc}"
		show_status
		echo ""
		echo -e "  ${green}1${nc}. Enable / change reboot time(s)"
		echo -e "  ${green}2${nc}. Disable auto reboot"
		echo -e "  ${green}3${nc}. Remove legacy installer reboot jobs"
		echo -e "  ${green}4${nc}. Back"
		echo ""
		read -r -p "Select [1-4]: " choice
		echo ""

		case "${choice}" in
			1)
				read -r -p "Enter 24-hour time(s), comma-separated [05:00]: " input
				input="${input:-05:00}"
				if write_schedule "${input}"; then
					remove_legacy
					echo -e "${green}Saved schedule:${nc} $(get_schedule)"
				else
					echo -e "${red}Could not save the schedule.${nc}"
					echo "Use HH:MM (hour 00-23, minute 00-59) and make sure /etc/cron.d is writable."
				fi
				read -r -p "Press Enter to continue..." _
				;;
			2)
				rm -f "${CRON_FILE}"
				remove_legacy
				restart_cron
				echo -e "${green}Auto reboot disabled.${nc}"
				read -r -p "Press Enter to continue..." _
				;;
			3)
				remove_legacy
				restart_cron
				echo -e "${green}Legacy installer reboot jobs removed.${nc}"
				read -r -p "Press Enter to continue..." _
				;;
			4)
				clear
				return 0
				;;
			*)
				;;
		esac
	done
}

require_root

case "${1:-}" in
	--default)
		if [ ! -f "${CRON_FILE}" ]; then
			remove_legacy
			if write_schedule "05:00"; then
				echo "Auto reboot default set to 05:00 (server time)."
			else
				echo "Failed to install the default auto reboot schedule." >&2
				exit 1
			fi
		fi
		;;
	--status)
		schedule="$(get_schedule)"
		if [ -n "${schedule}" ]; then
			echo "enabled ${schedule}"
		else
			echo "disabled"
		fi
		;;
	--disable)
		rm -f "${CRON_FILE}"
		remove_legacy
		restart_cron
		echo "Auto reboot disabled."
		;;
	"")
		interactive_menu
		;;
	*)
		echo "Usage: autoreboot [--default|--status|--disable]"
		exit 1
		;;
esac
