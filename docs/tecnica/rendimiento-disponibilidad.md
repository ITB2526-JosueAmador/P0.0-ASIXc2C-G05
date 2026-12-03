# Criterios de rendimiento y disponibilidad

## Capacidad según la configuración

Límites que se deducen de la configuración desplegada:

| Servicio | Parámetro | Valor | Capacidad resultante |
| :--- | :--- | :--- | :--- |
| Web (`nginx`) | `worker_connections` (sin `worker_processes`, que por defecto vale 1) | `1024` | Hasta unas 1024 conexiones simultáneas |
| Web (`gunicorn`) | `--workers 2` | `2` | 2 procesos trabajadores sirviendo Flask en `127.0.0.1:5000` |
| FTP | `pasv_min_port` y `pasv_max_port` | `40000`-`40100` | 101 puertos: como máximo 101 transferencias pasivas a la vez |
| FTP | `max_clients` y `max_per_ip` | `50` / `5` | Máximo 50 clientes totales y 5 por IP |
| DHCP | `range` | `10.0.20.100`-`10.0.20.200` | 101 direcciones para clientes |
| DHCP | `default-lease-time` / `max-lease-time` | `600` / `7200` s | Concesiones de 10 minutos (máximo 2 horas) |
| DNS | `$TTL` | `86400` s | Los clientes guardan las respuestas hasta 24 horas: un cambio de IP puede tardar ese tiempo en verse |

## Objetivos de rendimiento y disponibilidad

Objetivos operativos para el entorno de laboratorio:

| Criterio | Objetivo |
| :--- | :--- |
| Tiempo de respuesta de la web desde la INTRANET | Código `200` en menos de 0,2 s |
| Tiempo de respuesta del DNS para la zona local | Menos de 50 ms |
| Velocidad de transferencia FTP (fichero de 100 MB) | 10 MB/s o más |
| Consulta a MySQL desde `W-NNC` | Menos de 1 s |
| Obtención de IP por DHCP | Menos de 10 s |
| Servicios disponibles tras reiniciar un servidor | Arrancan solos en menos de 2 minutos |
| Recuperación del FTP tras una caída | Vuelve a funcionar al arrancar el servicio |
| Restauración de la base de datos desde una copia | Mismo número de filas que el original |

## Análisis de disponibilidad

En esta fase no hay redundancia: cada servicio está en un solo equipo.

- **`R-NNC` es un punto único de fallo.** Si cae, la INTRANET se queda sin Internet y sin acceso a la DMZ, aunque DNS, DHCP y MySQL siguen funcionando dentro de la INTRANET.
- **`B-NNC` concentra MySQL, DNS, DHCP y Nagios 4.** Si cae, la web se queda sin datos, los clientes no resuelven nombres, se pierde la monitorización y, cuando caduca la concesión DHCP (600 s por defecto), pierden la IP.
- **Recuperación:** todos los servicios están habilitados para arrancar con el sistema, la configuración y el código de la web están en este repositorio y `B-NNC` se puede reconstruir con [`scripts/b-nnc.sh`](../../scripts/b-nnc.sh). La base de datos se protege con copias (`mysqldump`, ver [mantenimiento](../administrador/mantenimiento.md)).

---

[Volver al índice](../../README.md)
