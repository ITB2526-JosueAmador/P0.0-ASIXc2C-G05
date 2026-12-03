# Orden de despliegue y dependencias

| Orden | Equipo | Sistema | Depende de | Motivo |
| :---: | :--- | :--- | :--- | :--- |
| 1 | `R-NNC` | Ubuntu Server 26.10 | - | Todas las zonas se comunican y salen a Internet a través de él |
| 2 | `B-NNC` | Ubuntu Server 26.10 | `R-NNC` | Necesita salida a Internet para instalar paquetes y descargar el CSV, y da DNS y DHCP al resto |
| 3 | `W-NNC` | Ubuntu Server 26.10 | `R-NNC`, `B-NNC` | La web consulta MySQL en `B-NNC` |
| 3 | `F-NNC` | Ubuntu Server 26.10 | `R-NNC`, `B-NNC` | Los clientes llegan a través del router y lo encuentran por nombre gracias al DNS |
| 4 | `PC-Linux`, `PC-W11` | Linux, Windows 11 | `B-NNC` | Reciben IP, puerta de enlace y DNS por DHCP |

---

[Volver al índice](../../README.md)
