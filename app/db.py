# Conexion a PostgreSQL. La app entra con la cuenta del rol de quien inicio sesion
# (09_seguridad.sql), asi la base decide que puede hacer cada uno.
import os

import psycopg2
from flask import session

BASE = {
    "host": os.environ.get("RV_HOST", "localhost"),
    "port": os.environ.get("RV_PUERTO", os.environ.get("PGPORT", "5432")),
    "dbname": os.environ.get("RV_BASE", "rutasvenezuela"),
}

# cuenta de la base que usa cada actor (None = todavia no inicio sesion)
CUENTAS = {
    None: ("app_publico", "publico123"),
    "visitante": ("app_visitante", "visitante123"),
    "guia": ("app_guia", "guia123"),
    "comercio": ("app_comercio", "comercio123"),
    "institucion": ("app_institucion", "institucion123"),
    "administrador": ("app_administrador", "administrador123"),
}


def conectar():
    usuario, clave = CUENTAS[session.get("actor")]
    con = psycopg2.connect(user=usuario, password=clave, **BASE)
    if session.get("id_usuario"):
        # las vistas de "lo mio" filtran por este valor (fn_usuario_actual)
        with con.cursor() as cur:
            cur.execute("SELECT set_config('rv.id_usuario', %s, false)", (str(session["id_usuario"]),))
    return con


def consultar(sql, parametros=()):
    """Corre un SELECT y devuelve (columnas, filas)."""
    con = conectar()
    try:
        with con.cursor() as cur:
            cur.execute(sql, parametros)
            columnas = [c.name for c in cur.description]
            filas = cur.fetchall()
        con.commit()
        return columnas, filas
    finally:
        con.close()


def ejecutar(sql, parametros=()):
    """Corre un CALL a un procedimiento. Devuelve la fila que retorna (si tiene INOUT) o None."""
    con = conectar()
    try:
        with con.cursor() as cur:
            cur.execute(sql, parametros)
            fila = cur.fetchone() if cur.description else None
        con.commit()
        return fila
    finally:
        con.close()


def mensaje_error(e):
    """El texto del RAISE EXCEPTION, o la explicacion que da la base (fn_explicar_error) del error de PostgreSQL."""
    diag = getattr(e, "diag", None)
    if not diag or not diag.message_primary:
        return str(e)
    if e.pgcode == "P0001":   # RAISE EXCEPTION de un trigger o procedimiento: ya viene claro
        return diag.message_primary
    try:
        _, filas = consultar("SELECT fn_explicar_error(%s, %s, %s, %s)",
                             (e.pgcode, diag.constraint_name, diag.column_name, diag.message_primary))
        return filas[0][0]
    except psycopg2.Error:
        return diag.message_primary
