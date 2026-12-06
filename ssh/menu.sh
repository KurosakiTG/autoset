#!/bin/bash
clear
m="\033[0;1;36m"
y="\033[0;1;37m"
yy="\033[0;1;32m"
yl="\033[0;1;33m"
wh="\033[0m"

echo -e "$y-------------------------------------------------------------$wh"
echo -e "$y             Telegram : jembot $wh"
echo -e "$y           Premium Auto Script By jembot $wh"
echo -e "$y-------------------------------------------------------------$wh"
echo ""
echo -e "$y SSH & OpenVPN $wh"
echo -e "$y-------------------------------------------------------------$wh"
echo -e "$yy 1$y.Create SSH & OpenVPN Account"
echo -e "$yy 2$y.Generate SSH & OpenVPN Trial Account"
echo -e "$yy 3$y.Extending SSH & OpenVPN Account Active Life"
echo -e "$yy 4$y.Check User Login SSH & OpenVPN"
echo -e "$yy 5$y.Daftar Member SSH & OpenVPN"
echo -e "$yy 6$y.Delete SSH & OpenVpn Account"
echo -e "$yy 7$y.Delete User Expired SSH & OpenVPN"
echo -e "$yy 8$y.Set up Autokill SSH"
echo -e "$yy 9$y.Displays Users Who Do Multi Login SSH"
echo -e "$yy 10$y.Restart All Service"
echo -e ""
echo -e "$y XRAYS / VMESS $wh"
echo -e "$y-------------------------------------------------------------$wh"
echo -e "$yy 11$y.Create Account XRAYS Vmess Websocket"
echo -e "$yy 12$y.Delete Account XRAYS Vmess Websocket"
echo -e "$yy 13$y.Extending Account XRAYS Vmess Active Life"
echo -e "$yy 14$y.Check User Login XRAYS Vmess"
echo -e "$yy 15$y.Renew Certificate XRAYS Account"
echo -e ""
echo -e "$y XRAYS / VLESS $wh"
echo -e "$y-------------------------------------------------------------$wh"
echo -e "$yy 16$y.Create Account XRAYS Vless Websocket"
echo -e "$yy 17$y.Delete Account XRAYS Vless Websocket"
echo -e "$yy 18$y.Extending Account XRAYS Vless Active Life"
echo -e "$yy 19$y.Check User Login XRAYS Vless"
echo -e ""
echo -e "$y XRAYS / TROJAN $wh"
echo -e "$y-------------------------------------------------------------$wh"
echo -e "$yy 20$y.Create Account XRAYS Trojan"
echo -e "$yy 21$y.Delete Account XRAYS Trojan"
echo -e "$yy 22$y.Extending Account XRAYS Trojan Active Life"
echo -e "$yy 23$y.Check User Login XRAYS Trojan"
echo -e ""
echo -e "$y TROJAN GO $wh"
echo -e "$y-------------------------------------------------------------$wh"
echo -e "$yy 24$y.Create Account Trojan Go"
echo -e "$yy 25$y.Delete Account Trojan Go"
echo -e "$yy 26$y.Extending Account Trojan Go Active Life"
echo -e "$yy 27$y.Check User Login Trojan Go"
echo ""
echo -e "$y SYSTEM $wh"
echo -e "$y-------------------------------------------------------------$wh"
echo -e "$yy 28$y.Add Or Change Subdomain Host For VPS"
echo -e "$yy 29$y.Change Port Of Some Service"
echo -e "$yy 30$y.Autobackup Data VPS"
echo -e "$yy 31$y.Backup Data VPS"
echo -e "$yy 32$y.Restore Data VPS"
echo -e "$yy 33$y.Webmin Menu"
echo -e "$yy 34$y.Limit Bandwith Speed Server"
echo -e "$yy 35$y.Check Usage of VPS Ram"
echo -e "$yy 36$y.Reboot VPS"
echo -e "$yy 37$y.Speedtest VPS"
echo -e "$yy 38$y.Displaying System Information"
echo -e "$yy 39$y.Info Script Auto Install"
echo -e "$y-------------------------------------------------------------$wh"
echo -e ""
read -p "Select From Options [ 1 - 39 ] : " menu
echo -e ""
case $menu in
1)
addssh
;;
2)
trialssh
;;
3)
renewssh
;;
4)
cekssh
;;
5)
member
;;
6)
delssh
;;
7)
delexp
;;
8)
autokill
;;
9)
ceklim
;;
10)
restart
;;
11)
addvmess
;;
12)
delvmess
;;
13)
renewvmess
;;
14)
cekvmess
;;
15)
certv2ray
;;
16)
addvless
;;
17)
delvless
;;
18)
renewvless
;;
19)
cekvless
;;
20)
addtrojan
;;
21)
deltrojan
;;
22)
renewtrojan
;;
23)
cektrojan
;;
24)
addtrgo
;;
25)
deltrgo
;;
26)
renewtrgo
;;
27)
cektrgo
;;
28)
addhost
;;
29)
changeport
;;
30)
autobackup
;;
31)
backup
;;
32)
restore
;;
33)
wbmn
;;
34)
limitspeed
;;
35)
ram
;;
36)
reboot
;;
37)
speedtest
;;
38)
info
;;
39)
about
;;
*)
clear
menu
;;
esac
