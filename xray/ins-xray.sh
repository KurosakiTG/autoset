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
domain=$(cat /etc/xray/domain)
export DEBIAN_FRONTEND=noninteractive

# HTTP-01 (--standalone) only works when the domain actually resolves here.
# Check that before contacting the CA so a missing/wrong A record (or a
# Cloudflare-proxied record) fails in seconds instead of polling for minutes.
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
		echo "  Add an A record pointing at this VPS, then re-run the installer." >&2
		echo "  On Cloudflare use 'DNS only' (grey cloud), not the orange proxy." >&2
		return 1
	fi
	if [[ -n "${want}" ]]; then
		for ip in ${resolved}; do
			[[ "${ip}" == "${want}" ]] && return 0
		done
		echo "ERROR: ${name} resolves to ${resolved}, but this VPS public IP is ${want}." >&2
		echo "  HTTP-01 cannot validate until the A record points here." >&2
		echo "  Fix the record (and disable the Cloudflare proxy), then re-run." >&2
		return 1
	fi
	return 0
}
apt-get install -y --no-install-recommends iptables iptables-persistent nftables curl socat xz-utils \
  wget apt-transport-https gnupg dnsutils lsb-release cron bash-completion chrony unzip
timedatectl set-ntp true
systemctl enable --now chrony 2>/dev/null || systemctl enable --now chronyd
timedatectl set-timezone Asia/Jakarta
chronyc sourcestats -v
chronyc tracking -v
date

# / / Ambil Xray Core Version Terbaru
# The /releases payload is minified and contains giant asset lines, so the old
# greedy sed captured the whole JSON blob and produced an invalid URL. Extract
# just the tag value.
latest_version="$(curl -fsSL https://api.github.com/repos/XTLS/Xray-core/releases/latest 2>/dev/null | grep -o '"tag_name": *"[^"]*"' | head -n 1 | sed -E 's/.*"v?([^"]*)"$/\1/')"
latest_version="${latest_version:-25.9.11}"
echo "Xray core version: ${latest_version}"

# / / Installation Xray Core
xraycore_link="https://github.com/XTLS/Xray-core/releases/download/v$latest_version/xray-linux-64.zip"

# / / Make Main Directory
mkdir -p /usr/bin/xray
mkdir -p /etc/xray

# / / Unzip Xray Linux 64
# Stop a running instance first so the old binary can be replaced, and keep the
# existing binary if the download or unzip fails (GitHub API rate limits are
# common on fresh VPSes).
systemctl stop xray 2>/dev/null || true
xray_tmp="$(mktemp -d)"
cd "${xray_tmp}" || exit 1
curl -fsSL "$xraycore_link" -o xray.zip
if unzip -q xray.zip; then
	rm -f xray.zip
	install -m 0755 xray /usr/local/bin/xray
else
	echo "WARNING: failed to download/unzip Xray core (${xraycore_link}); keeping any existing binary." >&2
fi
cd /root || exit 1

# Make Folder XRay
mkdir -p /var/log/xray/

sudo lsof -t -i tcp:80 -s tcp:listen | sudo xargs -r kill
cd /root/
wget -O acme.sh https://raw.githubusercontent.com/acmesh-official/acme.sh/master/acme.sh
bash acme.sh --install
rm -f acme.sh
cd .acme.sh
# Issue from Let's Encrypt by default. ZeroSSL enforces a 24h cooldown
# (retryafter=86400) after repeated failed validations, which is what makes a
# re-install fail with "retry value is too large". Override with
# ACME_SERVER=zerossl if needed.
ACME_SERVER="${ACME_SERVER:-letsencrypt}"
bash acme.sh --register-account --server "${ACME_SERVER}" -m admin@givpn.my.id >/dev/null 2>&1 || true

issue_cert() {
	# Xray binds port 80 for its non-TLS inbounds, so standalone HTTP-01 needs
	# it stopped. Saving the hooks also makes acme.sh's automatic renewal work.
	bash acme.sh --issue --server "$1" --standalone -d "${domain}" \
		--pre-hook "systemctl stop xray 2>/dev/null || true" \
		--post-hook "systemctl start xray 2>/dev/null || true"
}

cert_error() {
	echo "ERROR: certificate issuance failed for ${domain}." >&2
	echo "The CA is likely rate-limiting this domain/IP. Wait for the Retry-After" >&2
	echo "period, use another domain, or run this for details:" >&2
	echo "  cd /root/.acme.sh && bash acme.sh --issue --server ${ACME_SERVER} --standalone -d ${domain} --debug" >&2
}

# Do not force a new certificate on every install run.
if [[ -s /etc/xray/xray.crt && -s /etc/xray/xray.key ]] &&
   bash acme.sh --list 2>/dev/null | awk -v d="${domain}" '$1 == d { found = 1 } END { exit !found }'; then
	echo "Existing certificate for ${domain} found; skipping issuance."
else
	if ! preflight_domain "${domain}" "${MYIP}"; then
		exit 1
	fi
	if ! issue_cert "${ACME_SERVER}"; then
		if [[ "${ACME_SERVER}" == "letsencrypt" ]]; then
			echo "Let's Encrypt failed; retrying with ZeroSSL..." >&2
			bash acme.sh --register-account --server zerossl -m admin@givpn.my.id >/dev/null 2>&1 || true
			issue_cert zerossl || { cert_error; exit 1; }
		else
			cert_error
			exit 1
		fi
	fi
fi
bash acme.sh --installcert -d "${domain}" --fullchainpath /etc/xray/xray.crt --keypath /etc/xray/xray.key

uuid7=$(cat /proc/sys/kernel/random/uuid)
uuid1=$(cat /proc/sys/kernel/random/uuid)
uuid2=$(cat /proc/sys/kernel/random/uuid)
uuid3=$(cat /proc/sys/kernel/random/uuid)
uuid4=$(cat /proc/sys/kernel/random/uuid)
uuid5=$(cat /proc/sys/kernel/random/uuid)
uuid6=$(cat /proc/sys/kernel/random/uuid)
uuid="${uuid7}"

# // Certificate File
path_crt="/etc/xray/xray.crt"
path_key="/etc/xray/xray.key"

# Buat Config Xray
cat > /etc/xray/config.json << END
{
  "log": {
    "access": "/var/log/xray/access.log",
    "error": "/var/log/xray/error.log",
    "loglevel": "info"
  },
  "inbounds": [
    {
      "port": 8443,
      "protocol": "vmess",
      "settings": {
        "clients": [
          {
            "id": "${uuid1}",
            "alterId": 0
#xray-vmess-tls
          }
        ]
      },
      "streamSettings": {
        "network": "ws",
        "security": "tls",
        "tlsSettings": {
          "certificates": [
            {
              "certificateFile": "${path_crt}",
              "keyFile": "${path_key}"
            }
          ]
        },
        "tcpSettings": {},
        "kcpSettings": {},
        "httpSettings": {},
        "wsSettings": {
          "path": "/vmess/",
          "headers": {
            "Host": ""
          }
        },
        "quicSettings": {}
      }
    },
    {
      "port": 80,
      "protocol": "vmess",
      "settings": {
        "clients": [

          {
            "id": "${uuid2}",
            "alterId": 0
#xray-vmess-nontls
          }
        ]
      },
      "streamSettings": {
        "network": "ws",
        "security": "none",
        "tlsSettings": {},
        "tcpSettings": {},
        "kcpSettings": {},
        "httpSettings": {},
        "wsSettings": {
          "path": "/vmess/",
          "headers": {
            "Host": ""
          }
        },
        "quicSettings": {}
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls"
        ]
      }
    },
    {
      "port": 8444,
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${uuid3}"
#xray-vless-tls
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "ws",
        "security": "tls",
        "tlsSettings": {
          "certificates": [
            {
              "certificateFile": "${path_crt}",
              "keyFile": "${path_key}"
            }
          ]
        },
        "tcpSettings": {},
        "kcpSettings": {},
        "httpSettings": {},
        "wsSettings": {
          "path": "/vless/",
          "headers": {
            "Host": ""
          }
        },
        "quicSettings": {}
      },
      "domain": "$domain",
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls"
        ]
      }
    },
    {
      "port": 8445,
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${uuid4}"
#xray-vless-nontls
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "ws",
        "security": "none",
        "tlsSettings": {},
        "tcpSettings": {},
        "kcpSettings": {},
        "httpSettings": {},
        "wsSettings": {
          "path": "/vless/",
          "headers": {
            "Host": ""
          }
        },
        "quicSettings": {}
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls"
        ]
      }
    },
    {
      "port": 2083,
      "protocol": "trojan",
      "settings": {
        "clients": [
          {
            "password": "${uuid5}"
#xray-trojan
          }
        ],
        "fallbacks": [
          {
            "dest": 80
          }
        ]
      },
      "streamSettings": {
        "network": "tcp",
        "security": "tls",
        "tlsSettings": {
          "certificates": [
            {
              "certificateFile": "${path_crt}",
              "keyFile": "${path_key}"
            }
          ],
          "alpn": [
            "http/1.1"
          ]
        },
        "tcpSettings": {},
        "kcpSettings": {},
        "wsSettings": {},
        "httpSettings": {},
        "quicSettings": {}
      },
      "domain": "$domain"
     }
  ],
  "outbounds": [
    {
      "protocol": "freedom",
      "settings": {}
    },
    {
      "protocol": "blackhole",
      "settings": {},
      "tag": "blocked"
    },
    {
      "protocol": "freedom",
      "settings": {},
      "tag": "api"
    }
  ],
  "routing": {
    "rules": [
      {
        "type": "field",
        "ip": [
          "0.0.0.0/8",
          "10.0.0.0/8",
          "100.64.0.0/10",
          "169.254.0.0/16",
          "172.16.0.0/12",
          "192.0.0.0/24",
          "192.0.2.0/24",
          "192.168.0.0/16",
          "198.18.0.0/15",
          "198.51.100.0/24",
          "203.0.113.0/24",
          "::1/128",
          "fc00::/7",
          "fe80::/10"
        ],
        "outboundTag": "blocked"
      },
      {
        "inboundTag": [
          "api"
        ],
        "outboundTag": "api",
        "type": "field"
      },
      {
        "type": "field",
        "outboundTag": "blocked",
        "protocol": [
          "bittorrent"
        ]
      }
    ]
  },
  "stats": {},
  "api": {
    "services": [
      "StatsService"
    ],
    "tag": "api"
  },
  "policy": {
    "levels": {
      "0": {
        "statsUserDownlink": true,
        "statsUserUplink": true
      }
    },
    "system": {
      "statsInboundUplink": true,
      "statsInboundDownlink": true
    }
  }
}
END


# / / Installation Xray Service
cat > /etc/systemd/system/xray.service << END
[Unit]
Description=Xray Service Mod By SL
Documentation=https://nekopoi.care
After=network.target nss-lookup.target

[Service]
User=root
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
NoNewPrivileges=true
ExecStart=/usr/local/bin/xray -config /etc/xray/config.json
Restart=on-failure
RestartPreventExitStatus=23

[Install]
WantedBy=multi-user.target
END

# // Enable & Start Service
# Accept port Xray
iptables -I INPUT -m state --state NEW -m tcp -p tcp --dport 8443 -j ACCEPT
iptables -I INPUT -m state --state NEW -m udp -p udp --dport 8443 -j ACCEPT
iptables -I INPUT -m state --state NEW -m tcp -p tcp --dport 8444 -j ACCEPT
iptables -I INPUT -m state --state NEW -m udp -p udp --dport 8444 -j ACCEPT
iptables -I INPUT -m state --state NEW -m tcp -p tcp --dport 8445 -j ACCEPT
iptables -I INPUT -m state --state NEW -m udp -p udp --dport 8445 -j ACCEPT
iptables -I INPUT -m state --state NEW -m tcp -p tcp --dport 80 -j ACCEPT
iptables -I INPUT -m state --state NEW -m udp -p udp --dport 80 -j ACCEPT
iptables -I INPUT -m state --state NEW -m tcp -p tcp --dport 2083 -j ACCEPT
iptables -I INPUT -m state --state NEW -m udp -p udp --dport 2083 -j ACCEPT
iptables-save > /etc/iptables.up.rules
iptables-restore -t < /etc/iptables.up.rules
netfilter-persistent save
netfilter-persistent reload
systemctl daemon-reload
systemctl stop xray.service
systemctl start xray.service
systemctl enable xray.service
systemctl restart xray.service

# Install Trojan Go
latest_version="$(curl -fsSL "https://api.github.com/repos/p4gefau1t/trojan-go/releases/latest" 2>/dev/null | grep -o '"tag_name": *"[^"]*"' | head -n 1 | sed -E 's/.*"v?([^"]*)"$/\1/')"
# Fall back to the last published release when the GitHub API is rate-limited.
latest_version="${latest_version:-0.10.6}"
trojango_link="https://github.com/p4gefau1t/trojan-go/releases/download/v${latest_version}/trojan-go-linux-amd64.zip"
mkdir -p "/usr/bin/trojan-go"
mkdir -p "/etc/trojan-go"
trojan_tmp="$(mktemp -d)"
cd "${trojan_tmp}" || exit 1
if curl -fsSL "${trojango_link}" -o trojan-go.zip && unzip -q trojan-go.zip; then
	rm -f trojan-go.zip
	install -m 0755 trojan-go /usr/local/bin/trojan-go
else
	echo "WARNING: failed to download/unzip Trojan-Go (${trojango_link})." >&2
fi
cd /root || exit 1
mkdir /var/log/trojan-go/
touch /etc/trojan-go/akun.conf
touch /var/log/trojan-go/trojan-go.log

# Buat Config Trojan Go
cat > /etc/trojan-go/config.json << END
{
  "run_type": "server",
  "local_addr": "0.0.0.0",
  "local_port": 2087,
  "remote_addr": "127.0.0.1",
  "remote_port": 89,
  "log_level": 1,
  "log_file": "/var/log/trojan-go/trojan-go.log",
  "password": [
      "$uuid"
  ],
  "disable_http_check": true,
  "udp_timeout": 60,
  "ssl": {
    "verify": false,
    "verify_hostname": false,
    "cert": "/etc/xray/xray.crt",
    "key": "/etc/xray/xray.key",
    "key_password": "",
    "cipher": "",
    "curves": "",
    "prefer_server_cipher": false,
    "sni": "$domain",
    "alpn": [
      "http/1.1"
    ],
    "session_ticket": true,
    "reuse_session": true,
    "plain_http_response": "",
    "fallback_addr": "127.0.0.1",
    "fallback_port": 0,
    "fingerprint": "firefox"
  },
  "tcp": {
    "no_delay": true,
    "keep_alive": true,
    "prefer_ipv4": true
  },
  "mux": {
    "enabled": false,
    "concurrency": 8,
    "idle_timeout": 60
  },
  "websocket": {
    "enabled": true,
    "path": "/trojango",
    "host": "$domain"
  },
    "api": {
    "enabled": false,
    "api_addr": "",
    "api_port": 0,
    "ssl": {
      "enabled": false,
      "key": "",
      "cert": "",
      "verify_client": false,
      "client_cert": []
    }
  }
}
END

# Installing Trojan Go Service
cat > /etc/systemd/system/trojan-go.service << END
[Unit]
Description=Trojan-Go Service Mod By SL
Documentation=nekopoi.care
After=network.target nss-lookup.target

[Service]
User=root
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
NoNewPrivileges=true
ExecStart=/usr/local/bin/trojan-go -config /etc/trojan-go/config.json
Restart=on-failure
RestartPreventExitStatus=23

[Install]
WantedBy=multi-user.target
END

# Trojan Go Uuid
cat > /etc/trojan-go/uuid.txt << END
$uuid
END

# restart
iptables -I INPUT -m state --state NEW -m tcp -p tcp --dport 2086 -j ACCEPT
iptables -I INPUT -m state --state NEW -m udp -p udp --dport 2087 -j ACCEPT
iptables-save > /etc/iptables.up.rules
iptables-restore -t < /etc/iptables.up.rules
netfilter-persistent save
netfilter-persistent reload
systemctl daemon-reload
systemctl stop trojan-go
systemctl start trojan-go
systemctl enable trojan-go
systemctl restart trojan-go

cd /root
[[ -s /root/domain ]] || printf '%s\n' "${domain}" > /root/domain
cp -f /root/domain /etc/xray/domain 2>/dev/null || true

# Verify that the service really came up. Without this, a failed config write
# or a bad download leaves the VPS installed but with Xray not listening.
if [[ ! -s /etc/xray/config.json ]]; then
	echo "ERROR: /etc/xray/config.json was not created." >&2
	exit 1
fi
if ! /usr/local/bin/xray -test -config /etc/xray/config.json >/tmp/xray-test.log 2>&1; then
	echo "ERROR: Xray configuration test failed:" >&2
	cat /tmp/xray-test.log >&2
	exit 1
fi
rm -f /tmp/xray-test.log
if ! systemctl is-active --quiet xray; then
	echo "ERROR: xray.service is not running:" >&2
	journalctl -u xray --no-pager -n 30 >&2
	exit 1
fi
echo "Xray is running."
