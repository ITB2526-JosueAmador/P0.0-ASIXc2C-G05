# Servidor web W-NNC

![Gif Web Server.](../../Imagenes/webserver.gif)

| Campo | Valor |
| :--- | :--- |
| Hostname | `w-nnc` (alias `w-ncc` y `sitioitb.cat`) |
| Sistema | Ubuntu Server 26.10 |
| Zona | DMZ `10.0.10.0/24` |
| IP | `10.0.10.10/24` (interfaz `enp2s0`) |
| Puerta de enlace | `10.0.10.1` (`R-NNC`) |
| DNS | `8.8.8.8`, `1.1.1.1` (a través de `R-NNC`) |
| Servicios | Web HTTP/HTTPS (`nginx`), aplicación Python (`gunicorn` + Flask), SSH |
| Usuario | `bchecker` / `bchecker121` |

## Configuración de red de W-NNC

La interfaz `enp2s0` está conectada a la DMZ de `R-NNC` (`enp3s0`, `10.0.10.1`). Toda salida hacia Internet o hacia la INTRANET pasa por `R-NNC`.

```yaml
# /etc/netplan/01-w-nnc.yaml
network:
  version: 2
  ethernets:
    enp2s0:
      dhcp4: no
      addresses: [10.0.10.10/24]
      routes:
        - to: default
          via: 10.0.10.1
      nameservers:
        addresses: [8.8.8.8, 1.1.1.1]
```

```bash
sudo chmod 600 /etc/netplan/01-w-nnc.yaml
sudo netplan apply
ip -br a show enp2s0
ping -c2 10.0.10.1
```

## Sistema base y usuario de W-NNC

```bash
sudo hostnamectl set-hostname w-nnc
sudo sed -i 's/^127\.0\.1\.1.*/127.0.1.1 w-nnc.sitioitb.cat w-nnc w-ncc/' /etc/hosts

sudo useradd -m -s /bin/bash bchecker
echo "bchecker:bchecker121" | sudo chpasswd
sudo usermod -aG sudo bchecker
```

## Paquetes desde repositorios oficiales

```bash
sudo apt-get update
sudo apt-get install -y nginx ssl-cert openssh-server python3-flask python3-pymysql gunicorn mysql-client
sudo systemctl enable --now ssh
```

## Aplicación de consulta de datos

La aplicación web está desarrollada en Python con **Flask** y se ejecuta con **Gunicorn** detrás de **nginx** (proxy inverso). Se conecta al MySQL de `B-NNC` (`10.0.20.10:3306`, base de datos `equipaments`, usuario `bchecker`) en modo solo lectura para listar, buscar y filtrar por distrito los equipamientos educativos de Barcelona.

El código y los ficheros de configuración están en la carpeta [`web/`](../../web/) del repositorio:

- [`web/config.py`](../../web/config.py): parámetros de conexión a MySQL (`10.0.20.10:3306`, `equipaments`, `bchecker`).
- [`web/app.py`](../../web/app.py): aplicación Flask (ruta principal `/` con buscador, filtro por distrito y paginación, y `/health` para comprobación de estado).
- [`web/templates/index.html`](../../web/templates/index.html) y [`web/static/style.css`](../../web/static/style.css): plantilla HTML y hoja de estilos.
- [`web/sitioitb-web.service`](../../web/sitioitb-web.service): unidad `systemd` de Gunicorn en `127.0.0.1:5000`.
- [`web/nginx.conf`](../../web/nginx.conf): configuración completa de `nginx`.

Despliegue en `W-NNC` (asumiendo el repositorio clonado en `~/P0.0-ASIXc2C-G05`):

```bash
sudo mkdir -p /opt/sitioitb-web
sudo cp -r ~/P0.0-ASIXc2C-G05/web/* /opt/sitioitb-web/
sudo chown -R www-data:www-data /opt/sitioitb-web

sudo cp ~/P0.0-ASIXc2C-G05/web/sitioitb-web.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now sitioitb-web
```

## Configuración de nginx

Fichero `/etc/nginx/nginx.conf` (copia de [`web/nginx.conf`](../../web/nginx.conf)):

```nginx
events {
    worker_connections 1024;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;

    server {
        listen 80;
        listen [::]:80;
        listen 443 ssl;
        listen [::]:443 ssl;

        server_name sitioitb.cat www.sitioitb.cat;

        ssl_certificate /etc/ssl/certs/ssl-cert-snakeoil.pem;
        ssl_certificate_key /etc/ssl/private/ssl-cert-snakeoil.key;
        ssl_protocols TLSv1.2 TLSv1.3;

        location /static/ {
            alias /opt/sitioitb-web/static/;
        }

        location / {
            proxy_pass http://127.0.0.1:5000;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
    }
}
```

Se aplica y valida la configuración:

```bash
sudo cp ~/P0.0-ASIXc2C-G05/web/nginx.conf /etc/nginx/nginx.conf
sudo nginx -t
sudo systemctl enable --now nginx
sudo systemctl reload nginx
```

## Comprobación de W-NNC

```bash
systemctl is-active nginx sitioitb-web ssh
curl -I http://10.0.10.10/
curl -kI https://10.0.10.10/
curl -s http://10.0.10.10/health
nc -zv -w 3 10.0.20.10 3306
```

| Comprobación | Resultado esperado |
| :--- | :--- |
| Servicios | `active` (`nginx`, `sitioitb-web`, `ssh`) |
| Respuesta HTTP y HTTPS | `HTTP/1.1 200 OK` |
| Salud y conexión MySQL (`/health`) | `{"status":"ok","rows":...}` |
| Acceso al puerto `3306` en `B-NNC` | `succeeded` |

---

[Volver al índice](../../README.md)
