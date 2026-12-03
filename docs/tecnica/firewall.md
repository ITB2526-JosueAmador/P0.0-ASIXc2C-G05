# Firewall y conexiones

Matriz de conectividad entre zonas (origen en filas, destino en columnas). La política por defecto del router es **denegar** todo lo que no esté permitido, y siempre se acepta el tráfico de respuesta de conexiones ya establecidas (`ESTABLISHED, RELATED`).

| Origen \ Destino | Internet | DMZ | INTRANET |
| :--- | :---: | :---: | :---: |
| **Internet** | - | Solo servicios publicados (HTTP/HTTPS a `W-NNC`, FTP a `F-NNC`) | No |
| **DMZ** | Limitado (DNS, NTP, HTTP/HTTPS y ping) | - | Solo `W-NNC` → `B-NNC` (`3306/tcp`) |
| **INTRANET** | Sí (con NAT) | Sí (web, FTP, SSH y monitorización Nagios 4) | - |

Justificación de las reglas:

- **Internet → DMZ (restringido):** solo se exponen los puertos de los servicios públicos (`80`, `443` hacia `W-NNC`; `21` y `40000-40100` hacia `F-NNC`). El resto, SSH incluido, no es accesible desde fuera.
- **Internet → INTRANET (no):** la red privada no es accesible desde fuera y además está detrás de NAT.
- **DMZ → INTRANET (solo `W-NNC` → `B-NNC` por `3306/tcp`):** es la única excepción, porque la web consulta MySQL. Cualquier otro intento desde la DMZ hacia la red privada (incluido DNS o SSH) se bloquea.
- **INTRANET → Internet (sí, con NAT):** los clientes necesitan salida a Internet y `B-NNC` necesita reenviar consultas DNS externas, descargar el CSV y actualizar paquetes.
- **INTRANET → DMZ (sí):** los clientes usan la web y el FTP, los servidores de la DMZ se administran por SSH desde aquí y `B-NNC` ejecuta las sondas de monitorización de Nagios 4 (`ICMP`, `22`, `80`, `443`, `21`).
- **DMZ → Internet (limitado):** solo DNS (`53/tcp` y `53/udp`), NTP (`123/udp`), HTTP/HTTPS (`80/tcp`, `443/tcp`) y ping, lo necesario para resolver nombres externos, sincronizar la hora e instalar actualizaciones.

Puertos de cada servicio:

| Servicio | Puerto | Equipo | Accesible desde |
| :--- | :--- | :--- | :--- |
| Web (HTTP / HTTPS) | `80/tcp` y `443/tcp` | `W-NNC` | Internet e INTRANET |
| FTP (control) | `21/tcp` | `F-NNC` | Internet e INTRANET |
| FTP (datos, modo pasivo) | `40000-40100/tcp` | `F-NNC` | Internet e INTRANET |
| MySQL | `3306/tcp` | `B-NNC` | `W-NNC` (`10.0.10.10`) e INTRANET |
| DNS | `53/udp` y `53/tcp` | `B-NNC` | INTRANET |
| DHCP | `67/udp` | `B-NNC` | INTRANET |
| Nagios 4 (panel web) | `80/tcp` | `B-NNC` | INTRANET |
| SSH | `22/tcp` | Todos | INTRANET |

---

[Volver al índice](../../README.md)
