# Análisis de necesidades

| Necesidad | Solución adoptada |
| :--- | :--- |
| Publicar servicios sin exponer la red interna | DMZ separada (`10.0.10.0/24`) y política de denegar por defecto en `R-NNC` |
| Mostrar datos públicos desde la base de datos | Aplicación web Flask/Gunicorn detrás de `nginx` (HTTP y HTTPS) en `W-NNC` |
| Proteger la base de datos | MySQL en la INTRANET; desde la DMZ solo `W-NNC` llega al puerto `3306/tcp` y con usuario limitado a `SELECT` |
| Intercambiar ficheros con usuarios autenticados | FTP con `vsftpd`, sin acceso anónimo, con lista blanca, chroot, límites de conexión y FTPS (TLS 1.2/1.3) |
| Resolver los nombres de la organización | DNS BIND 9 con la zona `sitioitb.cat`, zonas inversas y `dnssec-validation auto` para la INTRANET |
| Configurar los puestos sin intervención manual | DHCP con `isc-dhcp-server` en la INTRANET |
| Dar salida a Internet a las redes privadas | NAT (`masquerade`) en la interfaz WAN de `R-NNC` |
| Vigilar el estado de equipos y servicios | Nagios 4 en `B-NNC` monitorizando `R-NNC`, `W-NNC`, `F-NNC` y `B-NNC` |
| Administrar los equipos en remoto | SSH en todos los equipos, accesible solo desde la INTRANET |
| Saber qué se ha cambiado y cuándo | Repositorio Git en GitHub con la configuración y la documentación |

---

[Volver al índice](../../README.md)
