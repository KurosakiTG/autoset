#!/bin/bash
# Manually configured domain. No API keys and no DNS provider automation.

IPV4="$(curl -fsS --max-time 10 https://ipv4.icanhazip.com 2>/dev/null || wget -qO- -T 10 https://ipv4.icanhazip.com 2>/dev/null || echo '')"

resolve_a() {
	local name="$1" out=""
	if command -v python3 >/dev/null 2>&1; then
		out="$(python3 - "$name" <<'PY' 2>/dev/null
import socket, sys
try:
    print(" ".join(sorted({ai[4][0] for ai in socket.getaddrinfo(sys.argv[1], None, socket.AF_INET)})))
except Exception:
    pass
PY
)"
	fi
	if [[ -z "${out}" ]] && command -v getent >/dev/null 2>&1; then
		out="$(getent ahostsv4 "$name" 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ' ')"
	fi
	if [[ -z "${out}" ]] && command -v dig >/dev/null 2>&1; then
		out="$(dig +short A "$name" 2>/dev/null | grep -E '^[0-9.]+$' | sort -u | tr '\n' ' ')"
	fi
	printf '%s' "${out% }"
}

resolve_aaaa() {
	local name="$1" out=""
	if command -v dig >/dev/null 2>&1; then
		out="$(dig +short AAAA "$name" 2>/dev/null | grep -E '^[0-9a-fA-F:]+$' | sort -u | tr '\n' ' ')"
	fi
	printf '%s' "${out% }"
}

vps_has_ip() {
	local wanted="$1" resolved="$2" ip
	for ip in ${resolved}; do
		[[ "${ip}" == "${wanted}" ]] && return 0
	done
	return 1
}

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

DOMAIN="$(printf '%s' "${DOMAIN}" | tr -d '[:space:]' | tr 'A-Z' 'a-z')"
DOMAIN="${DOMAIN#http://}"
DOMAIN="${DOMAIN#https://}"
DOMAIN="${DOMAIN%%/*}"
DOMAIN="${DOMAIN%%:*}"
DOMAIN="${DOMAIN%.}"

if [[ -z "${DOMAIN}" || ! "${DOMAIN}" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]]; then
	echo "ERROR: invalid domain." >&2
	exit 1
fi

DEFAULT_NS="ns.${DOMAIN}"
echo
echo "SlowDNS needs a nameserver host (the NS record that will point at ${DOMAIN})."
echo "Press Enter to use the default, or type your own (for example ns-edge.${DOMAIN#*.})."
read -rp "SlowDNS NS host [${DEFAULT_NS}]: " NS_INPUT
NS_DOMAIN="$(printf '%s' "${NS_INPUT}" | tr -d '[:space:]' | tr 'A-Z' 'a-z')"
NS_DOMAIN="${NS_DOMAIN#http://}"
NS_DOMAIN="${NS_DOMAIN#https://}"
NS_DOMAIN="${NS_DOMAIN%%/*}"
NS_DOMAIN="${NS_DOMAIN%%:*}"
NS_DOMAIN="${NS_DOMAIN%.}"
[[ -z "${NS_DOMAIN}" ]] && NS_DOMAIN="${DEFAULT_NS}"

if [[ ! "${NS_DOMAIN}" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]]; then
	echo "ERROR: invalid SlowDNS NS host." >&2
	exit 1
fi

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
echo "The certificate installer uses port 80 (HTTP-01), so:"
echo "  - the A record must resolve to this VPS;"
echo "  - keep the record on 'DNS only' in Cloudflare (disable the orange proxy);"
echo "  - inbound TCP 80 must be open in the provider firewall."

# Pre-flight: do not let acme.sh poll the CA for a domain that does not point
# here yet. HTTP-01 cannot succeed until the A record is visible in DNS.
while true; do
	echo
	read -rp "Press Enter to verify DNS (or type 'skip' to continue anyway): " READY
	case "${READY}" in
		skip|SKIP|s|S)
			echo "Skipping the DNS check; certificate issuance may fail."
			break
			;;
	esac

	RESOLVED="$(resolve_a "${DOMAIN}")"
	if [[ -z "${RESOLVED}" ]]; then
		echo "DNS not ready: ${DOMAIN} has no A record yet."
		continue
	fi
	if [[ -n "${IPV4}" ]] && ! vps_has_ip "${IPV4}" "${RESOLVED}"; then
		echo "DNS mismatch: ${DOMAIN} resolves to ${RESOLVED}, but this VPS is ${IPV4}."
		echo "  Fix the A record, or set Cloudflare to 'DNS only' (grey cloud)."
		continue
	fi

	AAAA="$(resolve_aaaa "${DOMAIN}")"
	if [[ -n "${AAAA}" ]]; then
		echo "Warning: ${DOMAIN} also has AAAA record(s): ${AAAA}"
		echo "  If IPv6 does not point at this VPS, HTTP-01 validation may fail."
	fi

	echo "DNS looks good: ${DOMAIN} -> ${RESOLVED}."
	break
done

NS_A="$(resolve_a "${NS_DOMAIN}")"
if [[ -n "${NS_A}" ]]; then
	echo "SlowDNS NS host resolves to: ${NS_A}"
else
	echo "Note: ${NS_DOMAIN} does not resolve yet. Add the NS record (and glue A if needed)."
fi
