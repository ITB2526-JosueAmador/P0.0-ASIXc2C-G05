# Gestión del proyecto

## Planificación

| Fase | Tareas principales | Responsable | Fecha | Estado |
| :--- | :--- | :--- | :--- | :--- |
| Análisis y diseño | Esquema de red, direccionamiento IP, matriz de conexiones y justificación técnica | Equipo `ASIXc2C-G05` | 19/10/2026 - 29/10/2026 | Completado |
| Router `R-NNC` | Interfaces (`ifupdown`), reenvío IPv4, cortafuegos y NAT con `nftables` | Equipo `ASIXc2C-G05` | 11/11/2026 | Completado |
| Servidor `B-NNC` | MySQL 8 + CSV Open Data BCN, BIND 9, `isc-dhcp-server`, SSH y `scripts/b-nnc.sh` | Equipo `ASIXc2C-G05` | 12/11/2026 - 03/12/2026 | Completado |
| Servidor FTP `F-NNC` | `vsftpd`, FTPS (TLS 1.2/1.3), lista blanca, límites y `chroot` | Equipo `ASIXc2C-G05` | 23/11/2026 - 03/12/2026 | Completado |
| Servidor web `W-NNC` | `nginx` (HTTP/HTTPS) y aplicación Flask/Gunicorn conectada a MySQL | Equipo `ASIXc2C-G05` | 22/10/2026 - 03/12/2026 | Completado |
| Monitorización | Nagios 4 (`nagios4` + `monitoring-plugins`) en `B-NNC` | Equipo `ASIXc2C-G05` | 03/12/2026 | Completado |
| Documentación | Documentación técnica, de administrador y de cliente | Equipo `ASIXc2C-G05` | Continua | Completado |

## Planificación en ProofHub

La planificación de tareas se organiza en ProofHub con un backlog y 3 sprints quincenales de 10 horas (5 horas por semana) a lo largo de 6 semanas hasta el 18/11/2026.

| Campo | Valor |
| :--- | :--- |
| Proyecto en ProofHub | `P0.0-ASIXc2C-G05` |
| Enlace al proyecto | [Tablero en ProofHub](https://itecbcn.proofhub.com/bappswift/#app/todos/project-9763754001/list-271639098455) |
| Grupo | `ASIXc2C-G05` |
| Duración | 6 semanas (07/10/2026 - 18/11/2026) |
| Sprints | 3 sprints quincenales de 10 horas |

| Sprint | Fechas | Objetivo | Tareas principales del backlog |
| :--- | :--- | :--- | :--- |
| Sprint 1 | 07/10/2026 - 20/10/2026 | Arquitectura inicial y diseño de red | Estructura del repositorio, esquema de red (`RedProyecto.png`), direccionamiento IP y flujo de interconexión |
| Sprint 2 | 21/10/2026 - 03/11/2026 | Servidor web base y cortafuegos | Configuración inicial de `nginx`, matriz de conectividad, reglas `nftables` y revisión de la justificación técnica |
| Sprint 3 | 04/11/2026 - 18/11/2026 | Despliegue de servicios e infraestructura | Configuración de `R-NNC`, servicios de `B-NNC` (MySQL, DNS, DHCP), servidor FTP `F-NNC`, aplicación web, monitorización y automatización |

### Capturas de ProofHub

#### Tablero inicial

![Tablero inicial en ProofHub.](../Imagenes/proofhub/inici.png)

#### Sprint 1 (07/10/2026 - 20/10/2026)

![Tablero y backlog del Sprint 1 en ProofHub.](../Imagenes/proofhub/sprint1.png)

#### Sprint 2 (21/10/2026 - 03/11/2026)

![Tablero y backlog del Sprint 2 en ProofHub.](../Imagenes/proofhub/sprint2.png)

#### Sprint 3 (04/11/2026 - 18/11/2026)

![Tablero y backlog del Sprint 3 en ProofHub.](../Imagenes/proofhub/sprint3.png)

## Recursos

| Máquina | Sistema | Interfaces | Software principal (repositorios oficiales) |
| :--- | :--- | :--- | :--- |
| `R-NNC` | Ubuntu Server 26.10 | `enp1s0` (WAN), `enp2s0` (sin uso), `enp3s0` (DMZ), `enp4s0` (INTRANET) | `ifupdown`, `nftables`, `openssh-server` |
| `W-NNC` | Ubuntu Server 26.10 | `enp2s0` (DMZ) | `nginx`, `python3-flask`, `python3-pymysql`, `gunicorn`, `ssl-cert`, `openssh-server` |
| `F-NNC` | Ubuntu Server 26.10 | `enp2s0` (DMZ) | `vsftpd`, `ssl-cert`, `openssh-server` |
| `B-NNC` | Ubuntu Server 26.10 | `enp3s0` (INTRANET) | `bind9`, `isc-dhcp-server`, `mysql-server`, `nagios4`, `monitoring-plugins`, `openssh-server`, `git`, `python3` |
| `PC-Linux` | Linux | 1 (DHCP) | Navegador y FileZilla |
| `PC-W11` | Windows 11 | 1 (DHCP) | Navegador y FileZilla |

## Control de tareas

Historial de la documentación y cambios en el repositorio:

| Fecha | Cambio |
| :--- | :--- |
| 19/10/2026 | Estructura inicial, esquema de red, tabla de direccionamiento, flujo de interconexión y gifs de los servicios |
| 22/10/2026 | Configuración inicial de `nginx` |
| 29/10/2026 | Firewall y conexiones, revisión de la justificación técnica y corrección del identificador `R-NNC` |
| 11/11/2026 | Configuración del router y reglas de la DMZ hacia Internet |
| 12/11/2026 | Configuración de `B-NNC` e índice general |
| 23/11/2026 | Configuración del servidor FTP (`F-NNC`) |
| 03/12/2026 | Unificación a Ubuntu Server 26.10, script `scripts/b-nnc.sh`, aplicación web Flask/Gunicorn en `web/`, monitorización con Nagios 4 y corrección de incoherencias técnicas |

## Riesgos técnicos y mejoras

| Riesgo | Impacto | Situación actual | Mejora propuesta |
| :--- | :--- | :--- | :--- |
| FTPS opcional en `F-NNC` | Si un cliente no usa TLS, credenciales y datos viajan sin cifrar | `force_local_logins_ssl=NO` y `force_local_data_ssl=NO` para mantener compatibilidad con FTP simple | Cambiar ambos a `YES` cuando todos los clientes usen FTPS |
| Certificados autofirmados | Los clientes muestran aviso al conectar por HTTPS o FTPS | Certificado `snakeoil` en `W-NNC` y `F-NNC` | Verificar la huella SHA-256 o desplegar una CA interna |
| Credenciales de laboratorio | Una credencial compartida da acceso `sudo` en los equipos | `bchecker` / `bchecker121`, fijadas por el enunciado | Fuera del laboratorio: contraseñas únicas, SSH por clave y `PasswordAuthentication no` |
| ISC DHCP sin mantenimiento | ISC finalizó el soporte de `isc-dhcp-server` y recomienda Kea | Servicio funcional con `isc-dhcp-server` | Migrar a Kea en una fase posterior |
| Deploy key con permiso de escritura | Si se compromete `B-NNC`, se podría modificar el repositorio | Clave SSH de despliegue con escritura | Usar una deploy key de solo lectura en servidores que únicamente ejecutan `git pull` |
| Puntos únicos de fallo | La caída de `R-NNC` o `B-NNC` interrumpe servicios dependientes | Sin redundancia en esta fase | Copias periódicas (`mysqldump` y Git); alta disponibilidad en fases posteriores |

El plan de prevención de riesgos laborales corresponde a las fases P0.2 y PF.

---

[Volver al índice](../README.md)
