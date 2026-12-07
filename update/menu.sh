#!/bin/bash
# cari apa tod
Exp2=$"Lifetime"
Name=$"Kurosakî"
# Color Validation
green='\e[32m'
red='\e[31m'
yell='\e[33m'
Red='\e[1;31m'
Green='\e[1;32m'
Blue='\e[1;34m'
Purple='\e[1;35m'
NC='\e[0m'
m="\033[0;1;36m"
y="\033[0;1;37m"
yy="\033[0;1;32m"
yl="\033[0;1;33m"
wh="\033[0m"
# IP INFO
MYIP=$(curl -sS ifconfig.me)
LOC=$(curl -sS ipinfo.io/country)
#ISP=$(curl -s ipinfo.io/org )
#CITY=$(curl -s ipinfo.io/city )
# TOTAL RAM
total_ram=` grep "MemTotal: " /proc/meminfo | awk '{ print $2}'`
totalram=$(($total_ram/1024))
# GETTING OS INFORMATION
source /etc/os-release
Tipe=$NAME
# GETTING DOMAIN NAME
Domen="$(cat /etc/xray/domain)"
sldomain="$(cat /root/nsdomain)"

# Repair the old ws-tls/stunnel wiring that broke SSH-over-WebSocket TLS after
# a reboot. Silent when everything is already correct, so this also fixes
# servers that are updated with the menu updater.
WSFIX="/usr/bin/autoset-wsfix"
if [ ! -x "${WSFIX}" ]; then
  wget -q -O "${WSFIX}" "https://raw.githubusercontent.com/kurosakitg/autoset/master/update/ws-repair.sh" 2>/dev/null \
    && chmod +x "${WSFIX}" 2>/dev/null || rm -f "${WSFIX}"
fi
if [ -x "${WSFIX}" ] && "${WSFIX}" --detect >/dev/null 2>&1; then
  echo -e "\e[1;34mRepairing SSH-over-WebSocket TLS...\e[0m"
  "${WSFIX}" || true
fi

clear
echo -e ""
echo -e "$y-------------------------------------------------$wh"
echo -e "\e[1;34m            Sytem Information\e[0m"
echo -e "$y-------------------------------------------------$wh"
echo -e " \e[1;34mHostname    \e[0m: $HOSTNAME"
echo -e " \e[1;34mOS Name     \e[0m: $Tipe"
echo -e " \e[1;34mTotal RAM   \e[0m: ${totalram}MB"
echo -e " \e[1;34mPublic IP   \e[0m: $MYIP"
echo -e " \e[1;34mCountry     \e[0m: $LOC"
#echo -e " \e[1;34mProvider    \e[0m: $ISP"
#echo -e " \e[1;34mCity        \e[0m: $CITY"
echo -e " \e[1;34mDomain      \e[0m: $Domen"
echo -e " \e[1;34mName Server \e[0m: $sldomain"
echo -e "$y-------------------------------------------------$wh"
echo -e "\e[1;34m                MENU\e[0m"
echo -e "$y-------------------------------------------------$wh"
echo -e "$yy 1$y.  SSH & OpenVPN MENU$wh"
echo -e "$yy 2$y.  XRAY VMESS MENU$wh"
echo -e "$yy 3$y.  XRAY VLESS MENU$wh"
echo -e "$yy 4$y.  XRAY TROJAN MENU$wh"
echo -e "$yy 5$y.  TROJAN GO MENU$wh"
echo -e "$yy 6$y.  CHECK ALL IP PORT$wh"
echo -e "$yy 7$y.  CHECK ALL SERVICE VPN$wh"
echo -e "$yy 8$y.  UPDATE MENU (Update)$wh"
echo -e "$yy 9$y.  sl-fix (Fix SSLH+WS-TLS)$wh"
echo -e "$yy 10$y. Settings$wh"
echo -e "$yy 11$y. Exit$wh"
echo -e "$y-------------------------------------------------$wh"
echo -e " \e[1;34mClient Name \e[0m: $Name"
echo -e " \e[1;34mExpired     \e[0m: $Exp2"
echo -e "$y-------------------------------------------------$wh"
echo -e "$yl            Telegram : T.me/KurosakiTG$wh"
echo -e "$y-------------------------------------------------$wh"
read -p "Select From Options [ 1 - 11 ] : " menu
case $menu in
1)
clear
sshovpnmenu
;;
2)
clear
vmessmenu
;;
3)
clear
vlessmenu
;;
4)
clear
trmenu
;;
5)
clear
trgomenu
;;
6)
clear
ipsaya
;;
7)
clear
running
;;
8)
clear
updatemenu
;;
9)
clear
sl-fix
;;
10)
clear
setmenu
;;
11)
clear
exit
;;
*)
clear
menu
;;
esac
