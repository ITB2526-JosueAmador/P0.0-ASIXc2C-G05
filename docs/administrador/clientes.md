# Clientes de la INTRANET

`PC-Linux` y `PC-W11` reciben su configuración de red automáticamente por DHCP desde `B-NNC`.

## Comprobación de red por DHCP

| Equipo | Comando | Resultado esperado |
| :--- | :--- | :--- |
| `PC-Linux` | `ip -br a` y `resolvectl status` | IP entre `10.0.20.100` y `10.0.20.200`; DNS `10.0.20.10` |
| `PC-W11` | `ipconfig /all` | IP entre `10.0.20.100` y `10.0.20.200`; puerta de enlace `10.0.20.1`; DNS `10.0.20.10` |

## Usuario `bchecker` en los clientes

Todos los equipos de la infraestructura disponen del usuario `bchecker` / `bchecker121` con permisos de administración.

En **`PC-Linux`** (como `root` o con `sudo`):

```bash
sudo useradd -m -s /bin/bash bchecker
echo "bchecker:bchecker121" | sudo chpasswd
sudo usermod -aG sudo bchecker
```

En **`PC-W11`** (desde Símbolo del sistema o PowerShell abierto como Administrador):

```cmd
net user bchecker bchecker121 /add
net localgroup Administradores bchecker /add
```

(Si el sistema está en inglés, el grupo es `Administrators` en lugar de `Administradores`.)

Para el uso de la web y del FTP desde estos equipos, ver la [documentación de cliente](../cliente.md).

---

[Volver al índice](../../README.md)
