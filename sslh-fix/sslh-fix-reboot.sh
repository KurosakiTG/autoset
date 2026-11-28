#!/bin/bash
# ==========================================

sleep 1
systemctl stop ws-tls 
pkill -f python3
systemctl stop sslh
systemctl daemon-reload
systemctl disable ws-tls
systemctl disable sslh
systemctl daemon-reload
systemctl enable sslh
systemctl enable ws-tls
systemctl start sslh 
systemctl start sslh 
systemctl restart sslh 
systemctl start ws-tls
systemctl restart ws-tls
sleep 1
restart
