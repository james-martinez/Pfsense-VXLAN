#!/bin/sh
# Read-only inspection of a running pfSense box for re-basing the VXLAN patch
# on 2.9.0 -> 2.9.2. Safe to run over the restricted pfSense shell via:
#   ssh host '/bin/sh -c "<this script>"'  (or pipe via ssh 'sh -s')
#
# Nothing here writes to the system.

echo "===[ version ]==="
echo "--- pkg version ---"
pkg-static info -x 'pfSense' 2>/dev/null || pkg-static query '%n-%v' 2>/dev/null | grep -i pfsense
echo "--- pfSense-version.inc ---"
grep -E "version|buildDate" /usr/local/pkg/pfSense_version.inc 2>/dev/null | head -5
cat /etc/version 2>/dev/null
cat /etc/version.build 2>/dev/null
echo "--- uname ---"
uname -a
freebsd-version 2>/dev/null

echo "===[ freebsd source commit baked into world ]==="
strings /usr/bin/uname 2>/dev/null | grep -iE 'freebsd.*git|SRC_ARG|git' | head -5
cat /usr/src/sys/conf/newversion.h 2>/dev/null | head -5

echo "===[ kernel module state ]==="
echo "--- kldstat vxlan ---"
kldstat 2>/dev/null | grep -i vxlan
echo "--- loader.conf.local ---"
cat /boot/loader.conf.local 2>/dev/null
echo "--- /boot/modules ---"
ls -la /boot/modules/ 2>/dev/null
echo "--- dmesg vxlan ---"
dmesg 2>/dev/null | grep -i -E 'vxlan|if_vxlan' | tail -20

echo "===[ patch leftovers from 2.9.0 ]==="
echo "--- patched-code markers in interfaces.inc ---"
grep -n 'vxlan' /etc/inc/interfaces.inc 2>/dev/null | head
grep -n 'vxlan' /etc/inc/util.inc 2>/dev/null | head
grep -n 'vxlan' /usr/local/www/interfaces_assign.php 2>/dev/null | head
ls -la /usr/local/www/interfaces_vxlan*.php 2>/dev/null
echo "--- /root/pkg-repo or package leftovers ---"
ls /usr/local/pkg/vxlan* 2>/dev/null

echo "===[ config.xml vxlan remnants ]==="
echo "--- current config vxlan refs ---"
grep -c -i vxlan /cf/conf/config.xml 2>/dev/null
echo "--- backup file ---"
ls -la /cf/conf/config.xml.bak.vxlan 2>/dev/null
grep -c -i vxlan /cf/conf/config.xml.bak.vxlan 2>/dev/null
echo "--- backup vxlan sections (names only) ---"
grep -i -E 'vxlan|<if>' /cf/conf/config.xml.bak.vxlan 2>/dev/null | head -40

echo "===[ boot failure evidence ]==="
echo "--- recent dmesg tail ---"
dmesg 2>/dev/null | tail -30
echo "--- recent PHP fatals ---"
tail -100 /var/log/filter.log 2>/dev/null | grep -i -E 'fatal|vxlan' | head -20
tail -200 /var/log/ppp.log /var/log/applat.log 2>/dev/null | grep -iE 'fatal|vxlan' | head -20
ls -la /var/crash 2>/dev/null
echo "--- boot log ---"
grep -iE 'vxlan|interfaces_assign|PHP Fatal' /var/log/boot.log 2>/dev/null | tail -20
grep -iE 'PHP Fatal|Segmentation' /var/log/lighttpd.error.log /var/logs/phperror.log 2>/dev/null | tail -20

echo "===[ md5/sha of patch-target files (current, clean 2.9.2) ]==="
for f in /etc/inc/interfaces.inc /etc/inc/interfaces_fast.inc /etc/inc/util.inc \
  /etc/rc.newwanip /usr/local/www/interfaces_assign.php /usr/local/www/interfaces_bridge.php \
  /usr/local/www/interfaces_gif.php /usr/local/www/interfaces_gre.php \
  /usr/local/www/interfaces_groups.php /usr/local/www/interfaces_lagg.php \
  /usr/local/www/interfaces_ppps.php /usr/local/www/interfaces_qinq.php \
  /usr/local/www/interfaces_vlan.php /usr/local/www/interfaces_vlan_edit.php \
  /usr/local/www/interfaces_wireless.php; do
  [ -f "$f" ] && sha256 -q "$f" 2>/dev/null | awk -v f="$f" '{print $1" "f}'
done

echo "===[ package/pkg info ]==="
pkg-static info php85 2>/dev/null | head -3
pkg-static info nginx 2>/dev/null | head -3
pkg-static info pfSense 2>/dev/null | head -5

echo "===[ interfaces at runtime ]==="
ifconfig -a 2>/dev/null | grep -E '^[a-z]+[0-9]+|vxlan|member' | head -40
echo "--- sysctl net.link.vxlan ---"
sysctl net.link.vxlan 2>/dev/null | head -10

echo "===[ done ]==="
