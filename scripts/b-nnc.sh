#!/usr/bin/env bash
# Script de provisión idempotente para B-NNC (Ubuntu Server 26.10)
# Servicios: SSH, BIND9 (DNS), isc-dhcp-server (DHCP), MySQL 8, Nagios 4.

set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Ejecuta este script con sudo: sudo bash $0" >&2
  exit 1
fi

IFACE="${B_NNC_IFACE:-enp3s0}"
CSV_URL="https://opendata-ajuntament.barcelona.cat/data/dataset/f36b60f2-9541-4d08-b0f9-b0a9313fab3d/resource/29d9ff10-6892-4f16-9012-d5c4997857e7/download"

echo "==> 1. Sistema base y usuario bchecker"
hostnamectl set-hostname b-nnc

if grep -q '^127\.0\.1\.1' /etc/hosts; then
  sed -i 's/^127\.0\.1\.1.*/127.0.1.1 b-nnc.sitioitb.cat b-nnc b-ncc/' /etc/hosts
else
  echo "127.0.1.1 b-nnc.sitioitb.cat b-nnc b-ncc" >> /etc/hosts
fi

if ! id bchecker &>/dev/null; then
  useradd -m -s /bin/bash bchecker
fi
echo "bchecker:bchecker121" | chpasswd
usermod -aG sudo bchecker

echo "==> 2. Instalación de paquetes desde repositorios oficiales"
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y \
  openssh-server \
  bind9 bind9utils dnsutils \
  isc-dhcp-server \
  mysql-server \
  git curl python3 \
  nagios4 monitoring-plugins apache2-utils

echo "==> 3. Red estática con Netplan (${IFACE} -> 10.0.20.10/24)"
if [[ -d /etc/cloud/cloud.cfg.d ]]; then
  echo "network: {config: disabled}" > /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
fi

cat > /etc/netplan/01-b-nnc.yaml <<EOF
network:
  version: 2
  ethernets:
    ${IFACE}:
      dhcp4: no
      addresses: [10.0.20.10/24]
      routes:
        - to: default
          via: 10.0.20.1
      nameservers:
        addresses: [127.0.0.1]
        search: [sitioitb.cat]
EOF
chmod 600 /etc/netplan/01-b-nnc.yaml
netplan apply

echo "==> 4. SSH"
systemctl enable --now ssh

echo "==> 5. DNS (BIND 9)"
cat > /etc/bind/named.conf.options <<'EOF'
options {
    directory "/var/cache/bind";
    listen-on { 127.0.0.1; 10.0.20.10; };
    allow-query { 127.0.0.1; 10.0.20.0/24; };
    recursion yes;
    allow-recursion { 127.0.0.1; 10.0.20.0/24; };
    forwarders { 8.8.8.8; 1.1.1.1; };
    dnssec-validation auto;
};
EOF

cat > /etc/bind/named.conf.local <<'EOF'
zone "sitioitb.cat" { type master; file "/etc/bind/db.sitioitb.cat"; };
zone "20.0.10.in-addr.arpa" { type master; file "/etc/bind/db.10.0.20"; };
zone "10.0.10.in-addr.arpa" { type master; file "/etc/bind/db.10.0.10"; };
EOF

cat > /etc/bind/db.sitioitb.cat <<'EOF'
$TTL 86400
@      IN SOA b-nnc.sitioitb.cat. admin.sitioitb.cat. ( 1 3600 900 604800 86400 )
@      IN NS  b-nnc.sitioitb.cat.
@      IN A   10.0.10.10
r      IN A   10.0.20.1
r-nnc  IN A   10.0.20.1
r-ncc  IN A   10.0.20.1
b-nnc  IN A   10.0.20.10
b-ncc  IN A   10.0.20.10
w-nnc  IN A   10.0.10.10
w-ncc  IN A   10.0.10.10
f-nnc  IN A   10.0.10.20
f-ncc  IN A   10.0.10.20
www    IN CNAME w-nnc
ftp    IN CNAME f-nnc
EOF

cat > /etc/bind/db.10.0.20 <<'EOF'
$TTL 86400
@   IN SOA b-nnc.sitioitb.cat. admin.sitioitb.cat. ( 1 3600 900 604800 86400 )
@   IN NS  b-nnc.sitioitb.cat.
1   IN PTR r-nnc.sitioitb.cat.
10  IN PTR b-nnc.sitioitb.cat.
EOF

cat > /etc/bind/db.10.0.10 <<'EOF'
$TTL 86400
@   IN SOA b-nnc.sitioitb.cat. admin.sitioitb.cat. ( 1 3600 900 604800 86400 )
@   IN NS  b-nnc.sitioitb.cat.
10  IN PTR w-nnc.sitioitb.cat.
20  IN PTR f-nnc.sitioitb.cat.
EOF

named-checkconf
named-checkzone sitioitb.cat /etc/bind/db.sitioitb.cat
named-checkzone 20.0.10.in-addr.arpa /etc/bind/db.10.0.20
named-checkzone 10.0.10.in-addr.arpa /etc/bind/db.10.0.10
systemctl enable --now named
systemctl restart named

echo "==> 6. DHCP (isc-dhcp-server)"
cat > /etc/default/isc-dhcp-server <<EOF
INTERFACESv4="${IFACE}"
INTERFACESv6=""
EOF

cat > /etc/dhcp/dhcpd.conf <<'EOF'
authoritative;
default-lease-time 600;
max-lease-time 7200;

subnet 10.0.20.0 netmask 255.255.255.0 {
    range 10.0.20.100 10.0.20.200;
    option routers 10.0.20.1;
    option domain-name-servers 10.0.20.10;
    option domain-name "sitioitb.cat";
    option broadcast-address 10.0.20.255;
}
EOF

dhcpd -t -cf /etc/dhcp/dhcpd.conf
systemctl enable --now isc-dhcp-server
systemctl restart isc-dhcp-server

echo "==> 7. MySQL 8 y carga de datos Open Data BCN"
MYSQL_CNF="/etc/mysql/mysql.conf.d/mysqld.cnf"
if grep -qE '^\s*bind-address\s*=' "${MYSQL_CNF}"; then
  sed -i 's/^\s*bind-address\s*=.*/bind-address = 0.0.0.0/' "${MYSQL_CNF}"
else
  printf '\nbind-address = 0.0.0.0\n' >> "${MYSQL_CNF}"
fi

if grep -qE '^\s*local_infile\s*=' "${MYSQL_CNF}"; then
  sed -i 's/^\s*local_infile\s*=.*/local_infile = 1/' "${MYSQL_CNF}"
else
  printf 'local_infile = 1\n' >> "${MYSQL_CNF}"
fi

systemctl enable --now mysql
systemctl restart mysql

mysql <<'SQL'
SET GLOBAL local_infile = 1;
CREATE DATABASE IF NOT EXISTS equipaments CHARACTER SET utf8mb4;
CREATE USER IF NOT EXISTS 'bchecker'@'localhost' IDENTIFIED BY 'bchecker121';
CREATE USER IF NOT EXISTS 'bchecker'@'10.0.10.10' IDENTIFIED BY 'bchecker121';
CREATE USER IF NOT EXISTS 'bchecker'@'10.0.20.%' IDENTIFIED BY 'bchecker121';
DROP USER IF EXISTS 'bchecker'@'10.0.10.%';
GRANT ALL PRIVILEGES ON equipaments.* TO 'bchecker'@'localhost';
GRANT SELECT ON equipaments.* TO 'bchecker'@'10.0.10.10';
GRANT ALL PRIVILEGES ON equipaments.* TO 'bchecker'@'10.0.20.%';
FLUSH PRIVILEGES;
SQL

curl -fsSL -o /tmp/equip.csv "${CSV_URL}"

if iconv -f UTF-16 -t UTF-8 /tmp/equip.csv -o /tmp/equip_utf8.csv 2>/dev/null; then
  mv /tmp/equip_utf8.csv /tmp/equip.csv
fi
sed -i '1s/^\xEF\xBB\xBF//; s/\r$//' /tmp/equip.csv

python3 - <<'PY'
import csv, re
with open('/tmp/equip.csv', encoding='utf-8') as f:
    hdr = next(csv.reader(f))
cols = []
for h in hdr:
    c = re.sub(r'[^a-z0-9]+', '_', h.strip().lower()).strip('_') or 'col'
    while c in cols:
        c += '_2'
    cols.append(c)
defs = ", ".join(f"`{c}` TEXT" for c in cols)
names = ",".join(f"`{c}`" for c in cols)
sql = (
    "DROP TABLE IF EXISTS equipaments;\n"
    f"CREATE TABLE equipaments (id INT AUTO_INCREMENT PRIMARY KEY, {defs}) CHARACTER SET utf8mb4;\n"
    "LOAD DATA LOCAL INFILE '/tmp/equip.csv' INTO TABLE equipaments CHARACTER SET utf8mb4 "
    f"FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '\"' LINES TERMINATED BY '\\n' IGNORE 1 ROWS ({names});\n"
)
with open('/tmp/load.sql', 'w', encoding='utf-8') as out:
    out.write(sql)
PY

mysql --local-infile=1 equipaments < /tmp/load.sql

echo "==> 8. Monitorización con Nagios 4"
a2enmod cgi rewrite auth_digest >/dev/null 2>&1 || true
a2enconf nagios4-cgi >/dev/null 2>&1 || true

# Usuario bchecker para el panel web de Nagios 4
printf 'bchecker:Nagios4:%s\n' "$(printf 'bchecker:Nagios4:bchecker121' | md5sum | awk '{print $1}')" > /etc/nagios4/htdigest.users
chown root:www-data /etc/nagios4/htdigest.users
chmod 640 /etc/nagios4/htdigest.users

if [[ -f /etc/nagios4/cgi.cfg ]]; then
  sed -i 's/^use_authentication=.*/use_authentication=1/' /etc/nagios4/cgi.cfg
  for key in authorized_for_system_information authorized_for_configuration_information authorized_for_system_commands authorized_for_all_services authorized_for_all_hosts authorized_for_all_service_commands authorized_for_all_host_commands; do
    if grep -q "^${key}=" /etc/nagios4/cgi.cfg; then
      sed -i "s/^${key}=.*/${key}=nagiosadmin,bchecker/" /etc/nagios4/cgi.cfg
    fi
  done
fi

cat > /etc/nagios4/conf.d/projecte-zero.cfg <<'EOF'
define host {
    use                     generic-host
    host_name               r-nnc
    alias                   Router R-NNC
    address                 10.0.20.1
    check_command           check-host-alive
}

define host {
    use                     generic-host
    host_name               w-nnc
    alias                   Servidor Web W-NNC
    address                 10.0.10.10
    check_command           check-host-alive
}

define host {
    use                     generic-host
    host_name               f-nnc
    alias                   Servidor FTP F-NNC
    address                 10.0.10.20
    check_command           check-host-alive
}

define host {
    use                     generic-host
    host_name               b-nnc
    alias                   Servidor B-NNC
    address                 10.0.20.10
    check_command           check-host-alive
}

define service {
    use                     generic-service
    host_name               r-nnc,w-nnc,f-nnc,b-nnc
    service_description     PING
    check_command           check_ping!100.0,20%!500.0,60%
}

define service {
    use                     generic-service
    host_name               r-nnc,w-nnc,f-nnc,b-nnc
    service_description     SSH
    check_command           check_ssh
}

define service {
    use                     generic-service
    host_name               w-nnc
    service_description     HTTP
    check_command           check_http
}

define service {
    use                     generic-service
    host_name               w-nnc
    service_description     HTTPS
    check_command           check_http!-S
}

define service {
    use                     generic-service
    host_name               f-nnc
    service_description     FTP
    check_command           check_ftp
}

define service {
    use                     generic-service
    host_name               b-nnc
    service_description     DNS
    check_command           check_tcp!53
}

define service {
    use                     generic-service
    host_name               b-nnc
    service_description     MySQL
    check_command           check_tcp!3306
}
EOF

nagios4 -v /etc/nagios4/nagios.cfg
systemctl enable --now apache2 nagios4
systemctl restart apache2 nagios4

echo "==> 9. Comprobaciones"
FAIL=0
check() {
  local desc="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    echo "[OK]   ${desc}"
  else
    echo "[FAIL] ${desc}"
    FAIL=1
  fi
}

for svc in ssh named isc-dhcp-server mysql nagios4 apache2; do
  check "Servicio ${svc} activo" systemctl is-active --quiet "${svc}"
done

check "Puerto 22 (SSH) escuchando" bash -c "ss -tln | grep -q ':22 '"
check "Puerto 3306 (MySQL) escuchando" bash -c "ss -tln | grep -q ':3306 '"
check "Puerto 53 (DNS) escuchando" bash -c "ss -uln | grep -q ':53 '"
check "Puerto 67 (DHCP) escuchando" bash -c "ss -uln | grep -q ':67 '"
check "Puerto 80 (Nagios4/Apache) escuchando" bash -c "ss -tln | grep -q ':80 '"

check "DNS r.sitioitb.cat -> 10.0.20.1" bash -c "[[ \"\$(dig +short r.sitioitb.cat @10.0.20.10)\" == \"10.0.20.1\" ]]"
check "DNS r-ncc.sitioitb.cat -> 10.0.20.1" bash -c "[[ \"\$(dig +short r-ncc.sitioitb.cat @10.0.20.10)\" == \"10.0.20.1\" ]]"
check "DNS w-nnc.sitioitb.cat -> 10.0.10.10" bash -c "[[ \"\$(dig +short w-nnc.sitioitb.cat @10.0.20.10)\" == \"10.0.10.10\" ]]"
check "DNS inverso 10.0.20.1 -> r-nnc.sitioitb.cat." bash -c "[[ \"\$(dig +short -x 10.0.20.1 @10.0.20.10)\" == \"r-nnc.sitioitb.cat.\" ]]"

ROW_COUNT=$(mysql -N -s -e "SELECT COUNT(*) FROM equipaments.equipaments;" 2>/dev/null || echo 0)
check "MySQL equipaments tiene filas (${ROW_COUNT})" test "${ROW_COUNT}" -gt 0
check "Configuración Nagios 4 válida" nagios4 -v /etc/nagios4/nagios.cfg

if [[ "${FAIL}" -ne 0 ]]; then
  echo "Algunas comprobaciones han fallado." >&2
  exit 1
fi
echo "Todas las comprobaciones han terminado en [OK]."
