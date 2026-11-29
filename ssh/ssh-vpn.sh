#!/bin/bash
# Cari apa tod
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
MYIP=$(wget -qO- ipinfo.io/ip);
MYIP2="s/xxxxxxxxx/$MYIP/g";
NET=$(ip -o $ANU -4 route show to default | awk '{print $5}');
source /etc/os-release
ver=$VERSION_ID

#detail nama perusahaan
country=ID
state=Jakarta
locality=Suka
organization=Mamah
organizationalunit=Muda
commonname=Sange
email=admin@givpn.my.id

# Restore a known-good PAM password stack. Do not fetch this from the
# network: an empty file or a 404 page here silently breaks passwd for every
# SSH/OpenVPN/Dropbear account created by the menus.
cat > /etc/pam.d/common-password <<'EOF'
password	[success=1 default=ignore]	pam_unix.so obscure sha512
password	requisite			pam_deny.so
password	required			pam_permit.so
EOF
chmod 644 /etc/pam.d/common-password

# go to root
cd

# Edit file /etc/systemd/system/rc-local.service
cat > /etc/systemd/system/rc-local.service <<-END
[Unit]
Description=/etc/rc.local
ConditionPathExists=/etc/rc.local
[Service]
Type=forking
ExecStart=/etc/rc.local start
TimeoutSec=0
StandardOutput=tty
RemainAfterExit=yes
SysVStartPriority=99
[Install]
WantedBy=multi-user.target
END

# nano /etc/rc.local
cat > /etc/rc.local <<-END
#!/bin/sh -e
# rc.local
# By default this script does nothing.
exit 0
END

# Ubah izin akses
chmod +x /etc/rc.local

# enable rc local
systemctl enable rc-local
systemctl start rc-local.service

# disable ipv6
echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6
sed -i '$ i\echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6' /etc/rc.local

# Refresh package lists only when setup did not already do it recently.
autoset_apt_update() {
	export DEBIAN_FRONTEND=noninteractive
	if [[ -f /root/.autoset-apt-updated ]] && find /root/.autoset-apt-updated -mmin -1440 >/dev/null 2>&1; then
		return 0
	fi
	apt-get -o Acquire::Languages=none update -y
	date +%s > /root/.autoset-apt-updated
}
autoset_apt_update
apt upgrade -y
apt dist-upgrade -y
apt-get remove --purge ufw firewalld -y
apt-get remove --purge exim4 -y

# install wget, curl and base tools (Debian 11/12 + Ubuntu 22/24)
apt-get install -y --no-install-recommends wget curl ca-certificates iproute2 net-tools \
  ruby make cmake coreutils rsyslog zip unzip nano sed gnupg bc jq \
  apt-transport-https build-essential dirmngr libxml-parser-perl neofetch \
  git lsof libsqlite3-dev zlib1g-dev gcc g++ libreadline-dev libssl-dev \
  python3 python3-pip python-is-python3 dos2unix

# set time GMT +7
ln -fs /usr/share/zoneinfo/Asia/Jakarta /etc/localtime

# set locale
sed -i 's/AcceptEnv/#AcceptEnv/g' /etc/ssh/sshd_config

# install
apt-get install -y --no-install-recommends bzip2 gzip coreutils screen rsyslog iftop htop zip unzip \
  curl nano sed gnupg bc apt-transport-https build-essential dirmngr \
  libxml-parser-perl neofetch git lsof
echo "clear" >> .profile
echo "neofetch" >> .profile

# install webserver
apt-get install -y --no-install-recommends nginx php-fpm php-cli php-mysql libxml-parser-perl
rm -f /etc/nginx/sites-enabled/default /etc/nginx/sites-available/default
curl -fsSL https://${akbarvpn}/nginx.conf -o /etc/nginx/nginx.conf
curl -fsSL https://${akbarvpn}/vps.conf -o /etc/nginx/conf.d/vps.conf
PHP_FPM_CONF="$(ls /etc/php/*/fpm/pool.d/www.conf 2>/dev/null | head -n1)"
if [[ -n "${PHP_FPM_CONF}" ]]; then
  sed -i 's#listen = /var/run/php-fpm.sock#listen = 127.0.0.1:9000#g' "${PHP_FPM_CONF}"
  sed -i 's#listen = /run/php/php-fpm.sock#listen = 127.0.0.1:9000#g' "${PHP_FPM_CONF}"
  PHP_VER="$(basename "$(dirname "$(dirname "$(dirname "${PHP_FPM_CONF}")")")")"
  systemctl enable --now "php${PHP_VER}-fpm" >/dev/null 2>&1 || true
  systemctl restart "php${PHP_VER}-fpm" >/dev/null 2>&1 || true
fi
id -u vps >/dev/null 2>&1 || useradd -m vps
mkdir -p /home/vps/public_html
echo "<?php phpinfo() ?>" > /home/vps/public_html/info.php
chown -R www-data:www-data /home/vps/public_html
chmod -R g+rw /home/vps/public_html
cd /home/vps/public_html
wget -O /home/vps/public_html/index.html "https://${akbarvpn}/index"
systemctl enable --now nginx
systemctl restart nginx
cd 

# install badvpn
cd
wget -O /usr/bin/badvpn-udpgw "https://${akbarvpn}/badvpn-udpgw64"
chmod +x /usr/bin/badvpn-udpgw
sed -i '$ i\screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:7100 --max-clients 500' /etc/rc.local
sed -i '$ i\screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:7200 --max-clients 500' /etc/rc.local
sed -i '$ i\screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:7300 --max-clients 500' /etc/rc.local
screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:7100 --max-clients 500
screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:7200 --max-clients 500
screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:7300 --max-clients 500


# setting port ssh
sed -i 's/Port 22/Port 22/g' /etc/ssh/sshd_config
sed -i '/Port 22/a Port 2253' /etc/ssh/sshd_config
echo "Port 22" >> /etc/ssh/sshd_config
echo "Port 42" >> /etc/ssh/sshd_config
sshd -t && (systemctl restart ssh 2>/dev/null || systemctl restart sshd)

# install dropbear
apt-get install -y --no-install-recommends dropbear
sed -i 's/NO_START=1/NO_START=0/g' /etc/default/dropbear
sed -i 's/DROPBEAR_PORT=22/DROPBEAR_PORT=143/g' /etc/default/dropbear
sed -i 's/DROPBEAR_EXTRA_ARGS=/DROPBEAR_EXTRA_ARGS="-p 109 -p 1153"/g' /etc/default/dropbear
grep -qxF '/bin/false' /etc/shells || echo '/bin/false' >> /etc/shells
grep -qxF '/usr/sbin/nologin' /etc/shells || echo '/usr/sbin/nologin' >> /etc/shells
systemctl enable --now dropbear
systemctl restart dropbear

# install squid (proxy dah nyala tod)
cd
apt-get install -y --no-install-recommends squid
curl -fsSL "https://${akbarvpn}/squid3.conf" -o /etc/squid/squid.conf
sed -i $MYIP2 /etc/squid/squid.conf
systemctl enable --now squid
systemctl restart squid

# Install SSLH
apt-get install -y --no-install-recommends sslh

cat > /etc/default/sslh <<-END
RUN=yes
DAEMON=/usr/sbin/sslh
DAEMON_OPTS="--user sslh --listen 0.0.0.0:443 --tls 127.0.0.1:777 --ssh 127.0.0.1:109 --openvpn 127.0.0.1:1194 --http 127.0.0.1:8880 --pidfile /run/sslh/sslh.pid -n"
END

# Ubuntu 24.04 ships a hardened native sslh.service with DynamicUser,
# ProtectSystem=strict, PrivateTmp and capability drops. Those conflict with
# the classic --user sslh / --pidfile options above, so the service fails to
# start. Install a plain unit matching the older Debian/Ubuntu behaviour.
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

# setting vnstat
apt-get install -y --no-install-recommends vnstat libsqlite3-dev
systemctl enable --now vnstat
systemctl restart vnstat
wget https://humdi.net/vnstat/vnstat-2.6.tar.gz
tar zxvf vnstat-2.6.tar.gz
cd vnstat-2.6
./configure --prefix=/usr --sysconfdir=/etc && make && make install
cd
vnstat -u -i $NET
sed -i 's/Interface "'""eth0""'"/Interface "'""$NET""'"/g' /etc/vnstat.conf
chown vnstat:vnstat /var/lib/vnstat -R
systemctl enable --now vnstat
systemctl restart vnstat
rm -f /root/vnstat-2.6.tar.gz
rm -rf /root/vnstat-2.6

# install stunnel (distro package; keeps the stunnel5 command/service name)
apt-get install -y --no-install-recommends stunnel4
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

#OpenVPN
wget https://${akbarvpn}/vpn.sh &&  chmod +x vpn.sh && ./vpn.sh

# install fail2ban
apt -y install fail2ban

# Instal DDOS Flate
if [ -d '/usr/local/ddos' ]; then
	echo; echo; echo "Please un-install the previous version first"
	exit 0
else
	mkdir /usr/local/ddos
fi
clear

# banner /etc/issue.net
echo "Banner /etc/issue.net" >>/etc/ssh/sshd_config
sed -i 's@DROPBEAR_BANNER=""@DROPBEAR_BANNER="/etc/issue.net"@g' /etc/default/dropbear

# Install BBR
#wget https://${akbarvpn}/bbr.sh && chmod +x bbr.sh && ./bbr.sh

# Ganti Banner
wget -O /etc/issue.net "https://${akbarvpn}/issue.net"

# blockir torrent
iptables -A FORWARD -m string --string "get_peers" --algo bm -j DROP
iptables -A FORWARD -m string --string "announce_peer" --algo bm -j DROP
iptables -A FORWARD -m string --string "find_node" --algo bm -j DROP
iptables -A FORWARD -m string --algo bm --string "BitTorrent" -j DROP
iptables -A FORWARD -m string --algo bm --string "BitTorrent protocol" -j DROP
iptables -A FORWARD -m string --algo bm --string "peer_id=" -j DROP
iptables -A FORWARD -m string --algo bm --string ".torrent" -j DROP
iptables -A FORWARD -m string --algo bm --string "announce.php?passkey=" -j DROP
iptables -A FORWARD -m string --algo bm --string "torrent" -j DROP
iptables -A FORWARD -m string --algo bm --string "announce" -j DROP
iptables -A FORWARD -m string --algo bm --string "info_hash" -j DROP
iptables-save > /etc/iptables.up.rules
iptables-restore -t < /etc/iptables.up.rules
netfilter-persistent save
netfilter-persistent reload

# download script
cd /usr/bin
wget -O addhost "https://${akbarvpn}/addhost.sh"
wget -O slhost "https://${akbarvpn}/slhost.sh"
wget -O setdomain "https://${akbarvpn}/setdomain.sh"
wget -O about "https://${akbarvpn}/about.sh"
wget -O limitspeed "https://${akbarvpn}/limitspeed.sh"
wget -O menu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/menu.sh"
wget -O addssh "https://${akbarvpn}/addssh.sh"
wget -O trialssh "https://${akbarvpn}/trialssh.sh"
wget -O delssh "https://${akbarvpn}/delssh.sh"
wget -O member "https://${akbarvpn}/member.sh"
wget -O delexp "https://${akbarvpn}/delexp.sh"
wget -O cekssh "https://${akbarvpn}/cekssh.sh"
wget -O restart "https://${akbarvpn}/restart.sh"
wget -O speedtest "https://${akbarvpn}/speedtest_cli.py"
wget -O info "https://${akbarvpn}/info.sh"
wget -O ram "https://${akbarvpn}/ram.sh"
wget -O renewssh "https://${akbarvpn}/renewssh.sh"
wget -O autokill "https://${akbarvpn}/autokill.sh"
wget -O ceklim "https://${akbarvpn}/ceklim.sh"
wget -O tendang "https://${akbarvpn}/tendang.sh"
wget -O clearlog "https://${akbarvpn}/clearlog.sh"
wget -O changeport "https://${akbarvpn}/changeport.sh"
wget -O portovpn "https://${akbarvpn}/portovpn.sh"
wget -O portwg "https://${akbarvpn}/portwg.sh"
wget -O porttrojan "https://${akbarvpn}/porttrojan.sh"
wget -O portsstp "https://${akbarvpn}/portsstp.sh"
wget -O portsquid "https://${akbarvpn}/portsquid.sh"
wget -O portvlm "https://${akbarvpn}/portvlm.sh"
wget -O xp "https://${akbarvpn}/xp.sh"
wget -O swapkvm "https://${akbarvpn}/swapkvm.sh"
wget -O addvmess "https://${akbarvpnn}/addv2ray.sh"
wget -O addvless "https://${akbarvpnn}/addvless.sh"
wget -O addtrojan "https://${akbarvpnn}/addtrojan.sh"
wget -O addgrpc "https://${akbarvpnn}/addgrpc.sh"
wget -O cekgrpc "https://${akbarvpnn}/cekgrpc.sh"
wget -O delgrpc "https://${akbarvpnn}/delgrpc.sh"
wget -O renewgrpc "https://${akbarvpnn}/renewgrpc.sh"
wget -O delvmess "https://${akbarvpnn}/delv2ray.sh"
wget -O delvless "https://${akbarvpnn}/delvless.sh"
wget -O deltrojan "https://${akbarvpnn}/deltrojan.sh"
wget -O cekvmess "https://${akbarvpnn}/cekv2ray.sh"
wget -O cekvless "https://${akbarvpnn}/cekvless.sh"
wget -O cektrojan "https://${akbarvpnn}/cektrojan.sh"
wget -O renewvmess "https://${akbarvpnn}/renewv2ray.sh"
wget -O renewvless "https://${akbarvpnn}/renewvless.sh"
wget -O renewtrojan "https://${akbarvpnn}/renewtrojan.sh"
wget -O certv2ray "https://${akbarvpnn}/certv2ray.sh"
wget -O addtrgo "https://${akbarvpnnn}/addtrgo.sh"
wget -O deltrgo "https://${akbarvpnnn}/deltrgo.sh"
wget -O renewtrgo "https://${akbarvpnnn}/renewtrgo.sh"
wget -O cektrgo "https://${akbarvpnnn}/cektrgo.sh"
wget -O portsshnontls "https://raw.githubusercontent.com/kurosakitg/autoset/master/websocket/portsshnontls.sh"
wget -O portsshws "https://raw.githubusercontent.com/kurosakitg/autoset/master/websocket/portsshws.sh"

wget -O ipsaya "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/ipsaya.sh"
wget -O sshovpnmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/sshovpn.sh"
wget -O l2tpmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/l2tpmenu.sh"
wget -O pptpmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/pptpmenu.sh"
wget -O sstpmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/sstpmenu.sh"
wget -O wgmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/wgmenu.sh"
wget -O ssmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/ssmenu.sh"
wget -O ssrmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/ssrmenu.sh"
wget -O vmessmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/vmessmenu.sh"
wget -O vlessmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/vlessmenu.sh"
wget -O grpcmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/grpcmenu.sh"
wget -O grpcupdate "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/grpcupdate.sh"
wget -O trmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/trmenu.sh"
wget -O trgomenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/trgomenu.sh"
wget -O setmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/setmenu.sh"
wget -O slowdnsmenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/slowdnsmenu.sh"
wget -O running "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/running.sh"
wget -O updatemenu "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/updatemenu.sh"
wget -O sl-fix "https://raw.githubusercontent.com/kurosakitg/autoset/master/sslh-fix/sl-fix"

chmod +x sl-fix
chmod +x ipsaya
chmod +x sshovpnmenu
chmod +x l2tpmenu
chmod +x pptpmenu
chmod +x sstpmenu
chmod +x wgmenu
chmod +x ssmenu
chmod +x ssrmenu
chmod +x vmessmenu
chmod +x vlessmenu
chmod +x grpcmenu
chmod +x grpcupdate
chmod +x trmenu
chmod +x trgomenu
chmod +x setmenu
chmod +x slowdnsmenu
chmod +x running
chmod +x updatemenu


chmod +x portsshnontls
chmod +x portsshws

chmod +x slhost
chmod +x setdomain
chmod +x addhost
chmod +x menu
chmod +x addssh
chmod +x trialssh
chmod +x delssh
chmod +x member
chmod +x delexp
chmod +x cekssh
chmod +x restart
chmod +x speedtest
chmod +x info
chmod +x about
chmod +x limitspeed
chmod +x autokill
chmod +x tendang
chmod +x ceklim
chmod +x ram
chmod +x renewssh
chmod +x clearlog
chmod +x changeport
chmod +x portovpn
chmod +x portwg
chmod +x porttrojan
chmod +x portsstp
chmod +x portsquid
chmod +x portvlm
chmod +x wbmn
chmod +x xp
chmod +x swapkvm
chmod +x addvmess
chmod +x addvless
chmod +x addtrojan
chmod +x addgrpc
chmod +x delgrpc
chmod +x delvmess
chmod +x delvless
chmod +x deltrojan
chmod +x cekgrpc
chmod +x cekvmess
chmod +x cekvless
chmod +x cektrojan
chmod +x renewgrpc
chmod +x renewvmess
chmod +x renewvless
chmod +x renewtrojan
chmod +x certv2ray
chmod +x addtrgo
chmod +x deltrgo
chmod +x renewtrgo
chmod +x cektrgo
for svc in nginx openvpn cron ssh dropbear fail2ban sslh stunnel5 vnstat squid; do
  systemctl restart "$svc" >/dev/null 2>&1 || true
done
echo "0 5 * * * root clearlog && reboot" >> /etc/crontab
echo "0 0 * * * root xp" >> /etc/crontab
echo "0 1 * * * root delexp" >> /etc/crontab
echo "10 4 * * * root clearlog && sslh-fix-reboot" >> /etc/crontab
echo "0 0 * * * root clearlog && reboot" >> /etc/crontab
echo "0 12 * * * root clearlog && reboot" >> /etc/crontab
echo "0 18 * * * root clearlog && reboot" >> /etc/crontab


# remove unnecessary files
cd
apt autoclean -y
apt -y remove --purge unscd
apt-get -y --purge remove samba*;
apt-get -y --purge remove apache2*;
apt-get -y --purge remove bind9*;
apt-get -y remove sendmail*
apt autoremove -y
# finishing
cd
chown -R www-data:www-data /home/vps/public_html
for svc in nginx openvpn cron ssh dropbear fail2ban sslh stunnel5 vnstat squid; do
  systemctl restart "$svc" >/dev/null 2>&1 || true
done
screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:7100 --max-clients 500
screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:7200 --max-clients 500
screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:7300 --max-clients 500
history -c
echo "unset HISTFILE" >> /etc/profile

cd
rm -f /root/key.pem
rm -f /root/cert.pem
rm -f /root/ssh-vpn.sh

# finihsing
clear
