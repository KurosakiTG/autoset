#!/bin/bash
# ==========================================

# Make sure the plain sslh unit is installed. Ubuntu 24.04's hardened native
# unit uses DynamicUser/ProtectSystem/PrivateTmp and breaks the classic
# --user/--pidfile options in /etc/default/sslh.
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
sleep 1
pkill -f "/usr/local/bin/ws-tls" 2>/dev/null || true
systemctl stop sslh 2>/dev/null || true
systemctl enable sslh 2>/dev/null || true
systemctl restart sslh 2>/dev/null || true
sleep 1
restart
