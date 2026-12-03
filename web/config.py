"""Configuración de conexión a MySQL para la aplicación web de W-NNC."""

import os

DB_CONFIG = {
    "host": os.environ.get("DB_HOST", "10.0.20.10"),
    "port": int(os.environ.get("DB_PORT", "3306")),
    "database": os.environ.get("DB_NAME", "equipaments"),
    "user": os.environ.get("DB_USER", "bchecker"),
    "password": os.environ.get("DB_PASSWORD", "bchecker121"),
    "charset": "utf8mb4",
    "connect_timeout": 5,
}

PAGE_SIZE = 25
