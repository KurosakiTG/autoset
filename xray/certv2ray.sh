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

# HTTP-01 (--standalone) needs the domain to resolve to this VPS. Fail fast
# instead of letting acme.sh poll the CA for minutes on a bad/missing record.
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

preflight_domain() {
	local name="$1" want="$2" resolved ip
	resolved="$(resolve_a "${name}")"
	if [[ -z "${resolved}" ]]; then
		echo "ERROR: ${name} has no A record in DNS." >&2
		echo "  Add an A record pointing at this VPS, then retry." >&2
		echo "  On Cloudflare use 'DNS only' (grey cloud), not the orange proxy." >&2
		return 1
	fi
	if [[ -n "${want}" ]]; then
		for ip in ${resolved}; do
			[[ "${ip}" == "${want}" ]] && return 0
		done
		echo "ERROR: ${name} resolves to ${resolved}, but this VPS public IP is ${want}." >&2
		echo "  Fix the A record (and disable the Cloudflare proxy), then retry." >&2
		return 1
	fi
	return 0
}

sudo lsof -t -i tcp:80 -s tcp:listen | sudo xargs -r kill
cd /root/
wget -O acme.sh https://raw.githubusercontent.com/acmesh-official/acme.sh/master/acme.sh
bash acme.sh --install
rm -f acme.sh
cd .acme.sh
echo "starting...., Port 80 will be stopped during the Cert install process"
# Let's Encrypt by default: ZeroSSL enforces a 24h cooldown after repeated
# failed validations ("retryafter=86400"). Override with ACME_SERVER=zerossl.
ACME_SERVER="${ACME_SERVER:-letsencrypt}"
bash acme.sh --register-account --server "${ACME_SERVER}" -m givpn11@gmail.com >/dev/null 2>&1 || true

# Only force reissue when explicitly asked: certv2ray --force.
issue_args=(--issue --server "${ACME_SERVER}" --standalone -d "${domain}")
acme_hooks=(--pre-hook "systemctl stop xray 2>/dev/null || true" --post-hook "systemctl start xray 2>/dev/null || true")
issue_args+=("${acme_hooks[@]}")
if [[ "${1:-}" == "--force" ]]; then
	issue_args+=(--force)
fi
if ! bash acme.sh "${issue_args[@]}"; then
	if [[ "${ACME_SERVER}" == "letsencrypt" ]]; then
		echo "Let's Encrypt failed; retrying with ZeroSSL..." >&2
		bash acme.sh --register-account --server zerossl -m givpn11@gmail.com >/dev/null 2>&1 || true
		issue_args=(--issue --server zerossl --standalone -d "${domain}")
		issue_args+=("${acme_hooks[@]}")
		[[ "${1:-}" == "--force" ]] && issue_args+=(--force)
		bash acme.sh "${issue_args[@]}" || {
			echo "ERROR: certificate issuance failed for ${domain}." >&2
			echo "The CA is rate-limiting this domain/IP. Wait, use another domain, or run:" >&2
			echo "  cd /root/.acme.sh && bash acme.sh --issue --server ${ACME_SERVER} --standalone -d ${domain} --debug" >&2
			exit 1
		}
	else
		echo "ERROR: certificate issuance failed for ${domain}." >&2
		echo "The CA is rate-limiting this domain/IP. Wait, use another domain, or run:" >&2
		echo "  cd /root/.acme.sh && bash acme.sh --issue --server ${ACME_SERVER} --standalone -d ${domain} --debug" >&2
		exit 1
	fi
fi
bash acme.sh --installcert -d "${domain}" --fullchainpath /etc/xray/xray.crt --keypath /etc/xray/xray.key

