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
akbarvpn="raw.githubusercontent.com/kurosakitg/autoset/master/sstp"

MYIP=$(wget -qO- ipv4.icanhazip.com);
MYIP2="s/xxxxxxxxx/$MYIP/g";
NIC=$(ip -o $ANU -4 route show to default | awk '{print $5}');
source /etc/os-release
OS=$ID
ver=$VERSION_ID
if [[ $OS == 'ubuntu' ]]; then
case "$ver" in
  18.04) yoi=Ubuntu18 ;;
  20.04) yoi=Ubuntu20 ;;
  22.04) yoi=Ubuntu22 ;;
  24.04) yoi=Ubuntu24 ;;
  *) yoi=Ubuntu24 ;;
esac
elif [[ $OS == 'debian' ]]; then
case "$ver" in
  9) yoi=Debian9 ;;
  10) yoi=Debian10 ;;
  11) yoi=Debian11 ;;
  12) yoi=Debian12 ;;
  *) yoi=Debian12 ;;
esac
fi
mkdir /home/sstp
touch /home/sstp/sstp_account
touch /var/lib/crot/data-user-sstp
#detail nama perusahaan
country=ID
state=Indonesia
locality=Indonesia
organization=infinity
organizationalunit=infinity
commonname=cdn.covid19.go.id
email=hayuk69@gmail.com

#install sstp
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
apt-get install -y --no-install-recommends build-essential cmake gcc git libpcre2-dev libssl-dev \
  liblua5.1-0-dev ppp linux-headers-$(uname -r)
rm -rf /opt/accel-ppp-code
git clone https://github.com/accel-ppp/accel-ppp.git /opt/accel-ppp-code
mkdir -p /opt/accel-ppp-code/build
cd /opt/accel-ppp-code/build/
cmake -DBUILD_IPOE_DRIVER=TRUE -DBUILD_VLAN_MON_DRIVER=TRUE -DCMAKE_INSTALL_PREFIX=/usr -DKDIR=/usr/src/linux-headers-`uname -r` -DLUA=TRUE -DCPACK_TYPE=$yoi ..
make
cpack -G DEB
dpkg -i accel-ppp.deb
mv /etc/accel-ppp.conf.dist /etc/accel-ppp.conf
wget -O /etc/accel-ppp.conf "https://${akbarvpn}/accel.conf"
sed -i $MYIP2 /etc/accel-ppp.conf
chmod +x /etc/accel-ppp.conf
systemctl start accel-ppp
systemctl enable accel-ppp
#gen cert sstp
cd /home/sstp
openssl genrsa -out ca.key 4096
openssl req -new -x509 -days 3650 -key ca.key -out ca.crt \
-subj "/C=$country/ST=$state/L=$locality/O=$organization/OU=$organizationalunit/CN=$commonname/emailAddress=$email"
openssl genrsa -out server.key 4096
openssl req -new -key server.key -out ia.csr \
-subj "/C=$country/ST=$state/L=$locality/O=$organization/OU=$organizationalunit/CN=$commonname/emailAddress=$email"
openssl x509 -req -days 3650 -in ia.csr -CA ca.crt -CAkey ca.key -set_serial 01 -out server.crt
cp /home/sstp/server.crt /home/vps/public_html/server.crt
iptables -I INPUT -m state --state NEW -m tcp -p tcp --dport 444 -j ACCEPT
iptables -I INPUT -m state --state NEW -m udp -p udp --dport 444 -j ACCEPT
iptables-save > /etc/iptables.up.rules
iptables-restore -t < /etc/iptables.up.rules
netfilter-persistent save > /dev/null
netfilter-persistent reload > /dev/null
#input perintah sstp
wget -O /usr/bin/addsstp https://${akbarvpn}/addsstp.sh && chmod +x /usr/bin/addsstp
wget -O /usr/bin/delsstp https://${akbarvpn}/delsstp.sh && chmod +x /usr/bin/delsstp
wget -O /usr/bin/ceksstp https://${akbarvpn}/ceksstp.sh && chmod +x /usr/bin/ceksstp
wget -O /usr/bin/renewsstp https://${akbarvpn}/renewsstp.sh && chmod +x /usr/bin/renewsstp
rm -f /root/sstp.sh
