# Monitorización de red

El objetivo del enunciado incluye un **monitor de redes** como una de las capas de la infraestructura. Se ha elegido **Nagios 4** (`nagios4` + `monitoring-plugins`) instalado desde los repositorios oficiales de Ubuntu Server 26.10.

## Ubicación y motivos

| Campo | Valor |
| :--- | :--- |
| Herramienta | Nagios 4 (`nagios4`, `monitoring-plugins`) |
| Equipo | `B-NNC` (`10.0.20.10`, zona INTRANET) |
| Comparte máquina con | MySQL, DNS, DHCP y SSH |
| Interfaz web | `http://b-nnc.sitioitb.cat/nagios4` (o `http://10.0.20.10/nagios4`) |
| Acceso | Usuario `bchecker` / `bchecker121` (autenticación Digest en Apache) |

Se instala en `B-NNC` (INTRANET) y no en la DMZ para que el panel de monitorización no quede expuesto a Internet y porque `R-NNC` ya permite a la INTRANET iniciar conexiones hacia la DMZ y hacia el propio router.

## Instalación y configuración

La instalación completa también está automatizada dentro de [`scripts/b-nnc.sh`](../../scripts/b-nnc.sh). Pasos manuales:

```bash
sudo apt-get update
sudo apt-get install -y nagios4 monitoring-plugins apache2-utils
sudo a2enmod cgi rewrite auth_digest
sudo a2enconf nagios4-cgi
```

Alta del usuario `bchecker` en el fichero de credenciales Digest de Nagios 4 (`/etc/nagios4/htdigest.users`, realm `Nagios4`):

```bash
printf 'bchecker:Nagios4:%s\n' "$(printf 'bchecker:Nagios4:bchecker121' | md5sum | awk '{print $1}')" | sudo tee /etc/nagios4/htdigest.users
sudo chown root:www-data /etc/nagios4/htdigest.users
sudo chmod 640 /etc/nagios4/htdigest.users
```

En `/etc/nagios4/cgi.cfg`, habilitar la autenticación y añadir `bchecker` a los permisos de consulta y comandos:

```ini
use_authentication=1
authorized_for_system_information=nagiosadmin,bchecker
authorized_for_configuration_information=nagiosadmin,bchecker
authorized_for_system_commands=nagiosadmin,bchecker
authorized_for_all_services=nagiosadmin,bchecker
authorized_for_all_hosts=nagiosadmin,bchecker
authorized_for_all_service_commands=nagiosadmin,bchecker
authorized_for_all_host_commands=nagiosadmin,bchecker
```

## Equipos y servicios vigilados

Fichero `/etc/nagios4/conf.d/projecte-zero.cfg`:

```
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
```

Validación y arranque de servicios:

```bash
sudo nagios4 -v /etc/nagios4/nagios.cfg
sudo systemctl enable --now apache2 nagios4
sudo systemctl restart apache2 nagios4
```

## Reglas de cortafuegos en `R-NNC`

La monitorización no requiere abrir tráfico adicional desde la DMZ hacia la INTRANET:

- **Desde `B-NNC` hacia la DMZ (`W-NNC` y `F-NNC`):** usa `iifname $INTRA oifname $DMZ accept` en la cadena `forward` de `/etc/nftables.conf` (ICMP, SSH `22/tcp`, HTTP `80/tcp`, HTTPS `443/tcp` y FTP `21/tcp`).
- **Desde `B-NNC` hacia `R-NNC`:** usa `ip protocol icmp accept` y `iifname $INTRA tcp dport 22 accept` en la cadena `input`.

## Comprobación

```bash
sudo nagios4 -v /etc/nagios4/nagios.cfg
systemctl is-active nagios4 apache2
curl -I --digest -u bchecker:bchecker121 http://10.0.20.10/nagios4/
```

---

[Volver al índice](../../README.md)
