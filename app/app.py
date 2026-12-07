# RutasVenezuela - aplicacion web (Flask)
# La app no tiene logica de negocio: muestra pantallas, llama a los procedimientos (CALL sp_...)
# y a las funciones (SELECT * FROM fn_...) de PostgreSQL, y muestra lo que devuelven.
# El paginado, la busqueda y el orden de las tablas tambien los hace la base (fn_tabla).
import csv
import io
import math

import psycopg2
from flask import Flask, Response, abort, flash, redirect, render_template, request, session, url_for
from werkzeug.datastructures import MultiDict

from db import consultar, ejecutar, mensaje_error
from pantallas import CATALOGO, CONSULTAS, FORMULARIOS, LISTAS, MENU, REPORTES
from pdf import tabla_en_pdf

app = Flask(__name__)
app.secret_key = "rutasvenezuela-ucab-2026"

FILAS_POR_PAGINA = 10


def actor():
    return session.get("actor")


def permitido(pantalla):
    return actor() in pantalla["roles"]


@app.context_processor
def datos_comunes():
    menu = MENU[actor()]
    return dict(menu=menu, LISTAS=LISTAS, CONSULTAS=CONSULTAS, REPORTES=REPORTES, FORMULARIOS=FORMULARIOS,
                CATALOGO=CATALOGO, actor=actor(), nombre=session.get("nombre"))


@app.template_global()
def url_con(**cambios):
    """La misma pagina con algunos parametros cambiados (para ordenar y paginar sin perder los filtros)."""
    args = request.args.to_dict()
    args.update({k: v for k, v in cambios.items()})
    return url_for(request.endpoint, **request.view_args, **args)


@app.template_filter()
def mostrar(valor):
    """Como se ve un valor en una celda."""
    if valor is None:
        return ""
    if isinstance(valor, bool):
        return "sí" if valor else "no"
    texto = str(valor)
    if len(texto) >= 16 and texto[10:11] == "T":   # fechas con hora que vienen en JSON
        texto = texto.replace("T", " ")[:16]
    if len(texto) == 8 and texto[2] == ":" and texto.endswith(":00"):   # horas: 08:00:00 -> 08:00
        texto = texto[:5]
    return texto


@app.template_filter()
def encabezado(columna):
    return columna.replace("_", " ").capitalize()


# ---------- inicio de sesion ----------

@app.route("/")
def inicio():
    # panel de indicadores: los numeros los calcula la base (fn_indicadores)
    try:
        _, indicadores = consultar("SELECT indicador, valor FROM fn_indicadores()")
    except psycopg2.Error as e:
        flash(mensaje_error(e), "error")
        indicadores = []
    return render_template("inicio.html", indicadores=indicadores)


@app.route("/entrar", methods=["GET", "POST"])
def entrar():
    if request.method == "POST":
        f = request.form
        try:
            columnas, filas = consultar("SELECT * FROM fn_iniciar_sesion(%s, %s, %s)",
                                        (f["actor"], f["identificador"], f["contrasena"]))
            datos = dict(zip(columnas, filas[0]))
            session.clear()
            session.update(datos)
            flash("Bienvenido, " + datos["nombre"])
            return redirect(url_for("inicio"))
        except psycopg2.Error as e:
            flash(mensaje_error(e), "error")
    return render_template("entrar.html")


@app.route("/salir")
def salir():
    session.clear()
    return redirect(url_for("inicio"))


# ---------- listados (vistas) ----------

def parametros_tabla():
    pagina = request.args.get("pagina", "1")
    return dict(buscar=request.args.get("buscar", ""),
                orden=request.args.get("orden") or None,
                desc=request.args.get("desc") == "1",
                pagina=int(pagina) if pagina.isdigit() and int(pagina) > 0 else 1,
                tamano=FILAS_POR_PAGINA)


def pedir_csv():
    return request.args.get("formato") in ("csv", "pdf")


def descargar(nombre, titulo, tabla, campos=()):
    """La tabla completa como CSV o como PDF, segun lo que se pidio."""
    if request.args.get("formato") == "pdf":
        return respuesta_pdf(nombre, titulo, tabla, campos)
    return respuesta_csv(nombre, tabla)


def respuesta_pdf(nombre, titulo, tabla, campos):
    """La tabla completa (con los filtros, la busqueda y el orden elegidos) como PDF."""
    filtros = []
    for c in campos:
        valor = request.args.get(c["nombre"]) if c["tipo"] != "sesion" else None
        if valor:
            filtros.append((c["etiqueta"], valor))
    if tabla["buscar"]:
        filtros.append(("Búsqueda", tabla["buscar"]))
    usuario = f"{session['nombre']} ({actor()})" if actor() else "Público"
    contenido = tabla_en_pdf(titulo, usuario, filtros, [encabezado(c) for c in tabla["columnas"]],
                             [[mostrar(f[c]) for c in tabla["columnas"]] for f in tabla["filas"]])
    return Response(contenido, mimetype="application/pdf",
                    headers={"Content-Disposition": f"attachment; filename={nombre}.pdf"})


def respuesta_csv(nombre, tabla):
    """La tabla completa (con la busqueda y el orden elegidos) como archivo CSV para Excel."""
    salida = io.StringIO()
    escritor = csv.writer(salida, delimiter=";")
    escritor.writerow(tabla["columnas"])
    for fila in tabla["filas"]:
        escritor.writerow([mostrar(fila[c]) for c in tabla["columnas"]])
    return Response("\ufeff" + salida.getvalue(), mimetype="text/csv",
                    headers={"Content-Disposition": f"attachment; filename={nombre}.csv"})


def armar_tabla(nombre, sql, argumentos, p):
    """Llama a fn_tabla o fn_tabla_funcion y prepara lo que necesita la plantilla."""
    if pedir_csv():
        # para el CSV se piden todas las filas en una sola pagina
        p = dict(p, pagina=1, tamano=100000)
    _, filas = consultar(sql, argumentos + (p["buscar"], p["orden"], p["desc"], p["pagina"], p["tamano"]))
    _, cols = consultar("SELECT columna FROM fn_columnas(%s)", (nombre,))
    total = filas[0][1] if filas else 0
    return dict(columnas=[c[0] for c in cols], filas=[f[0] for f in filas], total=total,
                paginas=max(math.ceil(total / FILAS_POR_PAGINA), 1), **p)


@app.route("/lista/<vista>")
def lista(vista):
    pantalla = LISTAS.get(vista)
    if not pantalla or not permitido(pantalla):
        abort(404)
    try:
        tabla = armar_tabla(vista, "SELECT * FROM fn_tabla(%s, %s, %s, %s, %s, %s)", (vista,), parametros_tabla())
        if pedir_csv():
            return descargar(vista, pantalla["titulo"], tabla)
    except psycopg2.Error as e:
        flash(mensaje_error(e), "error")
        tabla = None
    acciones = [a for a in pantalla["acciones"] if destino_permitido(a[1])]
    botones = [b for b in pantalla["botones"] if b in FORMULARIOS and permitido(FORMULARIOS[b])]
    return render_template("lista.html", pantalla=pantalla, vista=vista, tabla=tabla, acciones=acciones, botones=botones)


def destino_permitido(destino):
    if destino.startswith("c:"):
        return permitido(CONSULTAS[destino[2:]])
    return destino in FORMULARIOS and permitido(FORMULARIOS[destino])


@app.template_global()
def url_destino(destino, campo, valor):
    if destino.startswith("c:"):
        return url_for("consulta", clave=destino[2:], **{campo: valor, "ver": 1})
    return url_for("formulario", clave=destino, volver=request.full_path, **{campo: valor})


# ---------- formularios (procedimientos) ----------

def campos_del_actor(campos):
    """El administrador elige en una lista lo que a los demas se les toma de su sesion."""
    if actor() == "administrador":
        return [c.get("admin", c) for c in campos]
    return campos


def cargar_opciones(campos):
    """Opciones de las listas desplegables, todas sacadas de la base."""
    opciones = {}
    for c in campos:
        if c["tipo"] in ("lista", "varios"):
            _, filas = consultar("SELECT fila FROM fn_tabla(%s, '', %s, false, 1, 1000)", (c["vista"], c["texto"]))
            opciones[c["nombre"]] = [(f[0][c["valor"]], f[0][c["texto"]]) for f in filas]
        elif c["tipo"] == "opciones":
            _, filas = consultar("SELECT valor FROM fn_opciones(%s, %s)", (c["tabla"], c["columna"]))
            opciones[c["nombre"]] = [(f[0], f[0]) for f in filas]
        elif c["tipo"] == "fijas":
            opciones[c["nombre"]] = [(v, v) for v in c["valores"]]
    return opciones


def leer_valor(c, datos):
    """Toma el valor de un campo tal como lo escribio el usuario (sin validar: eso lo hace la base)."""
    if c["tipo"] == "sesion":
        valor = session.get(c["clave"])
        return None if valor is None else str(valor)
    if c["tipo"] == "varios" or c.get("multiple"):
        return datos.getlist(c["nombre"])
    texto = datos.get(c["nombre"], "").strip()
    if texto == "":
        return None
    if c["tipo"] == "lista_texto":
        return [x.strip() for x in texto.split(",") if x.strip()]
    return texto


def datos_actuales(pantalla):
    """Para los formularios de modificar: los datos que hay hoy en la base (vistas v_editar_* y v_mis_datos_*)."""
    if not pantalla.get("precargar"):
        return None
    vista, campo_clave = pantalla["precargar"]
    if campo_clave and not request.args.get(campo_clave):
        return None
    _, filas = consultar("SELECT fn_fila(%s, %s, %s)", (vista, campo_clave, request.args.get(campo_clave)))
    fila = filas[0][0] if filas else None
    if not fila:
        return None
    datos = MultiDict(request.args)
    for c in pantalla["campos"]:
        valor = fila.get(c["nombre"])
        if valor is None or c["nombre"] == campo_clave:
            continue
        if isinstance(valor, bool):
            valor = "true" if valor else "false"
        if c["tipo"] == "varios" or c.get("multiple"):
            datos.setlist(c["nombre"], str(valor).split(", "))
        else:
            datos[c["nombre"]] = str(valor)
    return datos


@app.route("/formulario/<clave>", methods=["GET", "POST"])
def formulario(clave):
    pantalla = FORMULARIOS.get(clave)
    if not pantalla or not permitido(pantalla):
        abort(404)
    campos = campos_del_actor(pantalla["campos"])
    if request.method == "POST":
        valores = tuple(leer_valor(c, request.form) for c in campos)
        try:
            fila = ejecutar(pantalla["sql"], valores)
            flash("Listo, se guardó correctamente." + (f" Código generado: {fila[0]}" if fila and fila[0] is not None else ""))
            return redirect(request.args.get("volver") or url_for("inicio"))
        except psycopg2.Error as e:
            flash(mensaje_error(e), "error")
    try:
        opciones = cargar_opciones(campos)
    except psycopg2.Error as e:
        flash(mensaje_error(e), "error")
        opciones = {}
    ayuda = None
    if pantalla.get("ayuda"):
        # tabla de apoyo (por ejemplo, los ids de los puntos para armar una ruta)
        _, cols = consultar("SELECT columna FROM fn_columnas(%s)", (pantalla["ayuda"],))
        _, filas = consultar("SELECT fila FROM fn_tabla(%s, '', NULL, false, 1, 200)", (pantalla["ayuda"],))
        ayuda = dict(columnas=[c[0] for c in cols], filas=[f[0] for f in filas])
    elegidos = request.form if request.method == "POST" else request.args
    if request.method == "GET":
        try:
            elegidos = datos_actuales(pantalla) or elegidos
        except psycopg2.Error as e:
            flash(mensaje_error(e), "error")
    return render_template("formulario.html", pantalla=pantalla, campos=campos, opciones=opciones,
                           elegidos=elegidos, ayuda=ayuda)


# ---------- consultas y reportes (funciones que devuelven una tabla) ----------

def pantalla_consulta(clave):
    return CONSULTAS.get(clave) or REPORTES.get(clave)


@app.route("/consulta/<clave>")
def consulta(clave):
    pantalla = pantalla_consulta(clave)
    if not pantalla or not permitido(pantalla):
        abort(404)
    campos = campos_del_actor(pantalla["campos"])
    tabla = None
    # se muestra de una vez si no hay datos obligatorios que pedir (por ejemplo, reportes con filtros opcionales)
    if request.args.get("ver") or all(c["tipo"] == "sesion" or c.get("opcional") for c in campos):
        argumentos = [leer_valor(c, request.args) for c in campos]
        try:
            tabla = armar_tabla(pantalla["funcion"], "SELECT * FROM fn_tabla_funcion(%s, %s::text[], %s, %s, %s, %s, %s)",
                                (pantalla["funcion"], [None if a is None else str(a) for a in argumentos]),
                                parametros_tabla())
            if pedir_csv():
                return descargar(clave, pantalla["titulo"], tabla, campos)
        except psycopg2.Error as e:
            flash(mensaje_error(e), "error")
    try:
        opciones = cargar_opciones(campos)
    except psycopg2.Error as e:
        flash(mensaje_error(e), "error")
        opciones = {}
    return render_template("consulta.html", pantalla=pantalla, clave=clave, campos=campos, opciones=opciones,
                           elegidos=request.args, tabla=tabla, es_reporte=clave in REPORTES)


@app.errorhandler(404)
def no_encontrada(e):
    return render_template("no_encontrada.html"), 404


if __name__ == "__main__":
    app.run(debug=True)
