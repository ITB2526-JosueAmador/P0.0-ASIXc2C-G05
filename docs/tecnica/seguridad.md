# Medidas de seguridad

- **Segmentación:** los servicios públicos están en la DMZ (`W-NNC` y `F-NNC`) y los datos, la monitorización y la infraestructura interna en la INTRANET (`B-NNC`).
- **Cortafuegos con estado y denegar por defecto:** `R-NNC` solo deja pasar lo que está permitido de forma explícita, y el tráfico de respuesta se acepta por el estado de la conexión.
- **Mínima exposición:** desde Internet solo se ven los puertos de la web (`80`, `443`) y del FTP (`21`, `40000-40100`); SSH y el panel de Nagios 4 no se publican fuera de la INTRANET.
- **Base de datos aislada y privilegio mínimo:** desde la DMZ solo `W-NNC` (`10.0.10.10`) llega a MySQL por el `3306/tcp`, y su usuario de base de datos solo tiene permiso `SELECT` sobre `equipaments`.
- **Web con TLS:** `nginx` incluye `mime.types` y sirve tanto HTTP (`80`) como HTTPS (`443`) con `TLSv1.2` y `TLSv1.3`.
- **FTP endurecido:** sin acceso anónimo, lista blanca de usuarios, cada usuario encerrado en su home (`chroot`), límites de conexión (`max_clients=50`, `max_per_ip=5`) y FTPS con TLS 1.2/1.3 (`ssl_tlsv1=NO` y `ssl_ciphers=HIGH`).
- **DNS restringido y con DNSSEC:** BIND 9 solo responde a la INTRANET y valida respuestas con `dnssec-validation auto`.
- **Administración:** SSH solo desde la INTRANET, también para el propio router.
- **GitHub sin contraseñas:** los servidores se autentican con una clave SSH propia.

---

[Volver al índice](../../README.md)
