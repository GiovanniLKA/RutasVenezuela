# RutasVenezuela

Sistema de base de datos (OLTP) para una plataforma de rutas turísticas y culturales de Venezuela: hitos, rutas fijas y dinámicas, paradas de transporte, comercios y guías, experiencias, credenciales digitales, evaluaciones e incidencias.

Proyecto de Sistemas de Bases de Datos I, UCAB, prof. Marlene Goncalves.
**Autor de la segunda entrega:** Giovanni Libertella.

## Ambiente de desarrollo

| | |
|---|---|
| Sistema gestor | **PostgreSQL 16** (PL/pgSQL, sin extensiones) |
| Aplicación web | **Python 3.10 o superior** con **Flask** y **psycopg2** |
| Sistema operativo | Windows 10/11 (también funciona en Linux o macOS) |
| Navegador | Cualquiera (Chrome, Edge, Firefox) |

## Estructura del repositorio

| Carpeta o archivo | Contenido |
|---|---|
| `sql/` | Scripts de la base de datos, numerados en el orden en que se ejecutan (ver `sql/LEEME.md`) |
| `app/` | Aplicación web: `app.py` (rutas), `db.py` (conexión), `pantallas.py` (qué muestra cada pantalla), `templates/` y `static/` |
| `crear_base.bat` | Crea la base completa en Windows con un doble clic |

## Paso a paso para desplegar

### 1. Instalar PostgreSQL 16

1. Descargar el instalador de https://www.postgresql.org/download/windows/ e instalarlo con las opciones por defecto (puerto **5432**).
2. Anotar la contraseña que se le pone al usuario `postgres`.
3. Agregar la carpeta `bin` de PostgreSQL al PATH para poder usar `psql` desde la terminal (por defecto `C:\Program Files\PostgreSQL\16\bin`). Para comprobarlo, abrir una terminal y escribir `psql --version`.

### 2. Crear la base de datos

**Opción A (Windows):** doble clic en `crear_base.bat`. Pide la contraseña de `postgres` una vez por script.

**Opción B (a mano, en cualquier sistema):** abrir una terminal en la carpeta del repositorio y correr, en este orden:

```
set PGCLIENTENCODING=UTF8
psql -U postgres -f sql/00_crear_bd.sql
psql -U postgres -d rutasvenezuela -f sql/01_tablas.sql
psql -U postgres -d rutasvenezuela -f sql/02_triggers.sql
psql -U postgres -d rutasvenezuela -f sql/03_innovaciones.sql
psql -U postgres -d rutasvenezuela -f sql/04_procedimientos.sql
psql -U postgres -d rutasvenezuela -f sql/05_vistas.sql
psql -U postgres -d rutasvenezuela -f sql/06_consultas.sql
psql -U postgres -d rutasvenezuela -f sql/07_reportes.sql
psql -U postgres -d rutasvenezuela -f sql/08_indices.sql
psql -U postgres -d rutasvenezuela -f sql/09_seguridad.sql
psql -U postgres -d rutasvenezuela -f sql/10_datos.sql
```

En Linux o macOS, la primera línea es `export PGCLIENTENCODING=UTF8`. **Esa línea es importante**: los scripts tienen tildes y eñes, y sin ella la terminal de Windows los lee mal.

Al terminar, `10_datos.sql` muestra cuántas filas quedaron en cada tabla. Ninguna debe estar en 0.

### 3. Instalar y correr la aplicación

En una terminal, desde la carpeta del repositorio:

```
py -m venv venv
venv\Scripts\activate
pip install -r app/requirements.txt
cd app
python app.py
```

En Linux o macOS: `python3 -m venv venv`, `source venv/bin/activate`, y lo demás igual.

Abrir **http://localhost:5000** en el navegador.

Si PostgreSQL no está en `localhost:5432`, antes de `python app.py` se puede indicar dónde está con las variables `RV_HOST`, `RV_PUERTO` y `RV_BASE` (por ejemplo `set RV_PUERTO=5433`).

### 4. Usuarios de prueba

Contraseña de todos: **clave123** (el administrador usa **admin123**).

| Entrar como | Identificador | Quién es |
|---|---|---|
| Visitante | `18456789` | María Fernanda Rodríguez (nivel Viajero, tiene una insignia) |
| Visitante | `20123456` | José Gregorio Hernández |
| Guía | `RTN-MER-0001` | Guía de Mérida |
| Guía | `RTN-FAL-0003` | Guía de Falcón |
| Comercio | `J-30123456-7` | Heladería Coromoto |
| Institución | `G-20000001-0` | Instituto del Patrimonio Cultural |
| Institución | `G-20000102-3` | Corporación Merideña de Turismo |
| Administrador | `admin` | Administrador del sistema |

Sin iniciar sesión también se pueden ver el catálogo y las consultas públicas, y registrarse como visitante.

### 5. Borrar todo

```
psql -U postgres -f sql/99_borrar_todo.sql
```

Borra las tablas, la base y las cuentas y roles creados por `09_seguridad.sql`. Después se puede volver al paso 2.

## Cómo está hecho

- **Toda la lógica está en la base de datos.**
  - Las reglas de integridad son CHECK, UNIQUE, claves foráneas y triggers (`02_triggers.sql`).
  - Cada alta, cambio o baja es un **procedimiento almacenado** (`04_procedimientos.sql`) que hace todos los inserts en una sola transacción.
  - Las consultas y los reportes son **funciones** (`06_consultas.sql`, `07_reportes.sql`).
  - La aplicación solo llama `CALL sp_...` y `SELECT * FROM fn_...`, y muestra el resultado o el mensaje de error de la base.
- **Paginado, búsqueda y orden.** Toda tabla de la aplicación tiene paginado, búsqueda y orden por columnas, y los hace la base con `fn_tabla` (sobre vistas) y `fn_tabla_funcion` (sobre el resultado de consultas y reportes). Para ordenar, se hace clic en el encabezado de una columna.
- **Seguridad** (`09_seguridad.sql`):
  - Un rol por actor (visitante, guía, comercio, institución, administrador) y uno público.
  - Una cuenta de conexión por rol, sin privilegios de sistema más allá de conectarse.
  - Privilegios sobre objetos: `SELECT` solo sobre vistas y `EXECUTE` solo sobre los procedimientos y funciones de cada rol. **Ningún rol tiene permisos sobre las tablas.**
  - Las contraseñas de los usuarios se guardan cifradas con sha256.
- **Reportes:** son reportes nativos de la aplicación web (REP-01 a REP-06). Cada uno tiene filtros y un botón para imprimir o guardar en PDF desde el navegador.
- **Nombres de las restricciones:** `PK_tabla`, `AK_tabla`, `FK_tabla_referenciada`, `DOM_tabla__columna` (dominio) y `EXP_tabla_R_n` (restricción explícita Rn del documento de diseño).
- **Pruebas de las restricciones:** al final de `sql/10_datos.sql` hay ejemplos comentados que **deben fallar** (R5, R6, R9, R10, R12, R13, R14, R16, R18, T5, T12), para mostrar que las reglas se cumplen.
