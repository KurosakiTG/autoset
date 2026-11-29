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
# Link Hosting Kalian
akbarvpn="raw.githubusercontent.com/kurosakitg/autoset/master/ssh"

# Link Hosting Kalian Untuk Xray
akbarvpnn="raw.githubusercontent.com/kurosakitg/autoset/master/xray"

# Link Hosting Kalian Untuk Trojan Go
akbarvpnnn="raw.githubusercontent.com/kurosakitg/autoset/master/trojango"

# Link Hosting Kalian Untuk Stunnel5
akbarvpnnnn="raw.githubusercontent.com/kurosakitg/autoset/master/stunnel5"

# initializing var
export DEBIAN_FRONTEND=noninteractive
MYIP=$(wget -qO- ipv4.icanhazip.com);
MYIP2="s/xxxxxxxxx/$MYIP/g";
NET=$(ip -o $ANU -4 route show to default | awk '{print $5}');
source /etc/os-release
ver=$VERSION_ID

#detail nama perusahaan
country=ID
state=Indonesia
locality=Indonesia
organization=akbarstorevpn
organizationalunit=akbarstorevpn
commonname=akbarstorevpn
email=akbarssh21@gmail.com

cd

# ssl
# Install SSLH
apt-get install -y sslh

cat > /etc/default/sslh <<-END
RUN=yes
DAEMON=/usr/sbin/sslh
DAEMON_OPTS="--user sslh --listen 0.0.0.0:443 --ssl 127.0.0.1:777 --ssh 127.0.0.1:109 --openvpn 127.0.0.1:1194 --http 127.0.0.1:8880 --pidfile /run/sslh/sslh.pid -n"
END

# Ubuntu 24.04 hardened sslh.service conflicts with --user/--pidfile.
cat > /etc/systemd/system/sslh.service <<'END'
[Unit]
Description=SSL/SSH multiplexer
After=network.target

[Service]
EnvironmentFile=/etc/default/sslh
ExecStartPre=/bin/mkdir -p /run/sslh
ExecStart=/usr/sbin/sslh --foreground $DAEMON_OPTS
KillMode=process
Restart=on-failure
RestartSec=2

[Install]
WantedBy=multi-user.target
END

systemctl daemon-reload
systemctl enable --now sslh
systemctl restart sslh


# ssl
# install stunnel (distro package; keeps the stunnel5 config/service name)
apt-get install -y stunnel4
mkdir -p /etc/stunnel5

# Download Config Stunnel5
cat > /etc/stunnel5/stunnel5.conf <<-END
foreground = no
pid = /run/stunnel5.pid
cert = /etc/xray/xray.crt
key = /etc/xray/xray.key
client = no
socket = a:SO_REUSEADDR=1
socket = l:TCP_NODELAY=1
socket = r:TCP_NODELAY=1

[dropbear]
accept = 445
connect = 127.0.0.1:109

[openssh]
accept = 777
connect = 127.0.0.1:443

[openvpn]
accept = 990
connect = 127.0.0.1:1194
END

cat > /etc/systemd/system/stunnel5.service << END
[Unit]
Description=Stunnel5 Service
Documentation=https://stunnel.org
After=network-online.target

[Service]
Type=forking
PIDFile=/run/stunnel5.pid
ExecStart=/usr/bin/stunnel4 /etc/stunnel5/stunnel5.conf
ExecReload=/bin/kill -HUP \$MAINPID

[Install]
WantedBy=multi-user.target
END

systemctl daemon-reload
systemctl enable --now stunnel5
systemctl restart stunnel5

#
for svc in nginx openvpn cron ssh dropbear fail2ban sslh stunnel5 vnstat; do
  systemctl restart "$svc" >/dev/null 2>&1 || true
done
