"""Aplicación web para consultar equipamientos educativos de Barcelona desde MySQL."""

from flask import Flask, jsonify, render_template, request
import pymysql
from pymysql.cursors import DictCursor

from config import DB_CONFIG, PAGE_SIZE

app = Flask(__name__)

# Columnas preferidas del CSV de Open Data BCN (se filtran contra las reales de la tabla)
PREFERRED_COLUMNS = [
    ("name", "Nombre"),
    ("institution_name", "Institución"),
    ("addresses_road_name", "Calle"),
    ("addresses_start_street_number", "Núm."),
    ("addresses_neighborhood_name", "Barrio"),
    ("addresses_district_name", "Distrito"),
    ("values_value", "Teléfono / Contacto"),
]


def get_connection():
    """Abre una conexión MySQL hacia B-NNC."""
    return pymysql.connect(cursorclass=DictCursor, **DB_CONFIG)


def get_table_columns(conn):
    """Obtiene los nombres de columna existentes en la tabla equipaments."""
    with conn.cursor() as cur:
        cur.execute("SHOW COLUMNS FROM equipaments")
        return [row["Field"] for row in cur.fetchall()]


@app.route("/health")
def health():
    """Endpoint de comprobación de estado para nginx y monitorización."""
    try:
        conn = get_connection()
        with conn.cursor() as cur:
            cur.execute("SELECT COUNT(*) AS total FROM equipaments")
            total = cur.fetchone()["total"]
        conn.close()
        return jsonify({"status": "ok", "rows": total}), 200
    except Exception as exc:
        return jsonify({"status": "error", "detail": str(exc)}), 503


@app.route("/")
def index():
    """Página principal con buscador, filtro por distrito y paginación."""
    query_text = request.args.get("q", "").strip()
    district_filter = request.args.get("districte", "").strip()
    try:
        page = max(1, int(request.args.get("page", "1")))
    except ValueError:
        page = 1

    error = None
    rows = []
    districts = []
    columns = []
    total_rows = 0
    total_pages = 1

    try:
        conn = get_connection()
        existing_cols = set(get_table_columns(conn))

        columns = [(col, label) for col, label in PREFERRED_COLUMNS if col in existing_cols]
        if not columns:
            fallback = [c for c in existing_cols if c != "id"][:6]
            columns = [(c, c) for c in fallback]

        select_sql = ", ".join(f"`{col}`" for col, _ in columns)
        has_district = "addresses_district_name" in existing_cols
        search_cols = [
            col for col in (
                "name",
                "institution_name",
                "addresses_road_name",
                "addresses_neighborhood_name",
                "addresses_district_name",
            )
            if col in existing_cols
        ]
        if not search_cols:
            search_cols = [col for col, _ in columns]

        where_clauses = []
        params = []

        if query_text and search_cols:
            like_val = f"%{query_text}%"
            or_parts = [f"COALESCE(`{col}`, '') LIKE %s" for col in search_cols]
            where_clauses.append("(" + " OR ".join(or_parts) + ")")
            params.extend([like_val] * len(search_cols))

        if district_filter and has_district:
            where_clauses.append("`addresses_district_name` = %s")
            params.append(district_filter)

        where_sql = (" WHERE " + " AND ".join(where_clauses)) if where_clauses else ""

        with conn.cursor() as cur:
            if has_district:
                cur.execute(
                    "SELECT DISTINCT `addresses_district_name` AS d "
                    "FROM equipaments "
                    "WHERE `addresses_district_name` IS NOT NULL AND `addresses_district_name` <> '' "
                    "ORDER BY d"
                )
                districts = [r["d"] for r in cur.fetchall()]

            cur.execute(f"SELECT COUNT(*) AS total FROM equipaments{where_sql}", params)
            total_rows = cur.fetchone()["total"]

            total_pages = max(1, (total_rows + PAGE_SIZE - 1) // PAGE_SIZE)
            if page > total_pages:
                page = total_pages
            offset = (page - 1) * PAGE_SIZE

            order_col = "name" if "name" in existing_cols else columns[0][0]
            cur.execute(
                f"SELECT {select_sql} FROM equipaments{where_sql} "
                f"ORDER BY `{order_col}` LIMIT %s OFFSET %s",
                params + [PAGE_SIZE, offset],
            )
            rows = cur.fetchall()

        conn.close()
    except Exception as exc:
        error = f"No se pudo consultar la base de datos en {DB_CONFIG['host']}: {exc}"

    return render_template(
        "index.html",
        rows=rows,
        columns=columns,
        districts=districts,
        query_text=query_text,
        district_filter=district_filter,
        page=page,
        total_pages=total_pages,
        total_rows=total_rows,
        error=error,
    )


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000)
