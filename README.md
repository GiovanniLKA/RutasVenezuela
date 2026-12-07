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
| `docs/` | Diseño de la primera entrega (ERE, modelo relacional, restricciones), dónde quedó implementada cada restricción, y capturas de la app |
| `tareas/` | La tarea programada diaria (`tarea_diaria.bat`) y el script que la registra en Windows (`programar_tarea.bat`) |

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

Para comprobar que todo funciona, `sql/11_pruebas.sql` prueba cada restricción, trigger, procedimiento, consulta, reporte y permiso. Muestra `OK` o `FALLO` en cada una y deshace lo que hace, así que los datos de prueba quedan iguales:

```
psql -U postgres -d rutasvenezuela -f sql/11_pruebas.sql
```

**Opción C (desde pgAdmin 4, sin terminal):** ningún script usa comandos propios de `psql`, así que todos se pueden correr desde el *Query Tool* de pgAdmin (abrir el archivo con el ícono de carpeta y ejecutar con **F5**):

1. Registrar el servidor: clic derecho en *Servers* → *Register* → *Server*. En *Connection*: host `localhost`, el puerto de PostgreSQL (5432, o 5433 si se usa el segundo servidor), usuario `postgres` y su contraseña.
2. Clic derecho en la base `postgres` → *Query Tool* → abrir `sql/00_crear_bd.sql` → F5.
3. Clic derecho en *Databases* → *Refresh*. Aparece `rutasvenezuela`.
4. Clic derecho en `rutasvenezuela` → *Query Tool*. En esa misma pestaña, abrir y ejecutar uno por uno, en orden, `01_tablas.sql` a `10_datos.sql`. Cada archivo corre completo en una sola transacción: si algo falla, no queda nada a medias.
5. Para las pruebas: abrir `11_pruebas.sql` en esa misma pestaña y ejecutar. Los `OK` y `FALLO` salen en la pestaña *Messages*.

Para verlo todo en pgAdmin: `rutasvenezuela` → *Schemas* → *public* → *Tables*, *Views*, *Functions*, *Procedures*. Los triggers de cada tabla están dentro de la tabla, en *Triggers*.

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

Si PostgreSQL no está en `localhost:5432`, antes de `python app.py` se puede indicar dónde está con las variables `RV_HOST`, `RV_PUERTO` y `RV_BASE`. La app también toma el puerto de `PGPORT`, el mismo que usa `psql`.

### Si el puerto 5432 ya está ocupado

Pasa cuando en la computadora ya hay otro PostgreSQL instalado (por ejemplo, como servicio de Windows). Se puede usar un segundo servidor en otro puerto, por ejemplo el 5433, y avisarle a todo con una sola variable antes de empezar:

```
set PGPORT=5433
crear_base.bat
cd app
python app.py
```

`crear_base.bat`, la app y `psql` toman el puerto de `PGPORT`. Para la tarea programada, el puerto se cambia en `tareas\tarea_diaria.bat`.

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

### 5. Programar la tarea diaria (opcional)

Hay reglas que dependen de la fecha de hoy y no pueden ser un CHECK ni un trigger: las credenciales emitidas cuyo día ya pasó quedan vencidas, y las incidencias activas cuya fecha (o prórroga) venció deben cerrarse o prorrogarse (R11). Las revisa el procedimiento `sp_tareas_diarias`.

Para que corra solo todos los días a las 12:05 am, doble clic en `tareas\programar_tarea.bat`. Así queda registrado en el Programador de tareas de Windows. La tarea entra con la cuenta `app_tareas`, que solo puede ejecutar ese procedimiento, y deja lo que hizo en `tareas\registro.txt`. Para correrla en el momento: `schtasks /run /tn "RutasVenezuela tareas diarias"`, o desde la app como administrador («Correr las tareas diarias ahora»).

Se usa el Programador de tareas de Windows porque la extensión `pg_cron` de PostgreSQL no está disponible para Windows.

### 6. Borrar todo

Son dos scripts:

1. `sql/98_borrar_tablas.sql`, conectado a `rutasvenezuela`: borra las 50 tablas (con ellas sus vistas y triggers) y las cuentas y roles creados por `09_seguridad.sql`.
2. `sql/99_borrar_todo.sql`, conectado a `postgres`: borra la base. Usa `WITH (FORCE)`, así que funciona aunque la app o pgAdmin estén conectados.

Desde la terminal:

```
psql -U postgres -d rutasvenezuela -f sql/98_borrar_tablas.sql
psql -U postgres -f sql/99_borrar_todo.sql
```

Desde pgAdmin: *Query Tool* sobre `rutasvenezuela` → abrir `98_borrar_tablas.sql` → F5. Después, *Query Tool* sobre `postgres` → abrir `99_borrar_todo.sql` → F5, y *Refresh* en *Databases*.

Después se puede volver al paso 2. Si alguna vez se borra solo la base, sin `98_borrar_tablas.sql`, no pasa nada: `09_seguridad.sql` borra las cuentas y roles que hayan quedado antes de crearlos otra vez.

## Cómo está hecho

- **Toda la lógica está en la base de datos.**
  - Las reglas de integridad son CHECK, UNIQUE, claves foráneas y triggers (`02_triggers.sql`).
  - Cada alta, cambio o baja es un **procedimiento almacenado** (`04_procedimientos.sql`) que hace todos los inserts en una sola transacción.
  - Las consultas y los reportes son **funciones** (`06_consultas.sql`, `07_reportes.sql`).
  - La aplicación solo llama `CALL sp_...` y `SELECT * FROM fn_...`, y muestra el resultado o el mensaje de error de la base.
- **Creación y modificación de tablas.** `01_tablas.sql` crea las tablas con `CREATE TABLE` (claves y dominios) y luego agrega las restricciones explícitas del negocio con `ALTER TABLE ... ADD CONSTRAINT`. Los `UPDATE` están en los procedimientos de modificación (`sp_modificar_...`).
- **Paginado, búsqueda y orden.** Toda tabla de la aplicación tiene paginado, búsqueda y orden por columnas, y los hace la base con `fn_tabla` (sobre vistas) y `fn_tabla_funcion` (sobre el resultado de consultas y reportes). Para ordenar, se hace clic en el encabezado de una columna.
- **Seguridad** (`09_seguridad.sql`):
  - Un rol por actor (visitante, guía, comercio, institución, administrador) y uno público.
  - Una cuenta de conexión por rol, sin privilegios de sistema más allá de conectarse.
  - Privilegios sobre objetos: `SELECT` solo sobre vistas y `EXECUTE` solo sobre los procedimientos y funciones de cada rol. **Ningún rol tiene permisos sobre las tablas.**
  - Las contraseñas de los usuarios se guardan cifradas con sha256.
  - La tarea programada usa su propia cuenta (`app_tareas`), que solo puede ejecutar `sp_tareas_diarias`.

### ¿Una cuenta de base de datos por rol o una por usuario?

| | Una cuenta por **rol** (la elegida) | Una cuenta por **usuario** |
|---|---|---|
| Conexión desde la app | La app conoce las 6 contraseñas de las cuentas de rol y entra con la del actor que inició sesión. | La app necesitaría la contraseña de PostgreSQL de cada persona en cada petición: guardarla (insegura) o pedirla siempre. |
| Registro de usuarios nuevos | Un procedimiento inserta en las tablas. La app no necesita privilegios especiales. | Registrar a alguien es crear un rol en el servidor (`CREATE ROLE`): la app tendría que tener privilegio para crear roles, que es mucho poder. |
| Contraseñas | Cifradas con sha256 en la tabla `usuario`, como pide el modelo. | Las guarda PostgreSQL. La tabla `usuario` del modelo quedaría sin uso. |
| Quién ve qué | Cada procedimiento recibe el usuario de la sesión, y las vistas «mis_» filtran por `fn_usuario_actual()`. | PostgreSQL sabe quién es cada uno (`current_user`), lo que permite auditoría por persona. |
| Mantenimiento | 6 cuentas fijas. | Un rol por cada usuario de la plataforma (miles), más sus permisos. |

Se eligió una cuenta por rol. Los privilegios siguen siendo distintos para cada actor y los controla PostgreSQL, sin darle a la app el poder de crear roles ni manejar contraseñas de la base. Lo que se pierde es la auditoría por persona dentro de PostgreSQL. A cambio, cada operación queda registrada con el usuario que la hizo (`id_usuario_genera`, el documento del visitante, el validador, etc.).
- **Reportes:** son reportes nativos de la aplicación web (REP-01 a REP-06). Cada uno tiene filtros y botones para descargarlo en **PDF** (con título, fecha, usuario y filtros aplicados) o en CSV. Los listados también se descargan en PDF y CSV. Los datos los calcula la base; la app solo les da formato (`app/pdf.py`, con la librería reportlab).
- **Formularios de modificar:** se abren con los datos actuales del registro. Esos datos salen de las vistas `v_editar_*` y `v_mis_datos_*` (una columna por campo del formulario), leídas con `fn_fila`.
- **Mensajes de error:** cuando no se cumple una restricción, `fn_explicar_error` devuelve un texto claro con el nombre de la restricción. Por ejemplo: *La fecha de fin del evento no puede ser anterior a la de inicio (EXP_EVENTO_TEMPORAL_R_15)*. Las restricciones `EXP_` tienen un comentario con su regla (`COMMENT ON CONSTRAINT`).
- **Página de inicio:** un panel de indicadores (hitos, rutas, paradas activas, credenciales canjeadas, incidencias activas…) calculado por la función `fn_indicadores`.
- **Nombres de las restricciones:** `PK_tabla`, `AK_tabla`, `FK_tabla_referenciada`, `DOM_tabla__columna` (dominio) y `EXP_tabla_R_n` (restricción explícita Rn del documento de diseño).
- **Pruebas:** `sql/11_pruebas.sql` (52 pruebas) y, al final de `sql/10_datos.sql`, ejemplos comentados que **deben fallar**, para mostrarlos uno por uno. En `docs/LEEME.md` está dónde quedó implementada cada restricción del diseño.

## Capturas

Página de inicio con el panel de indicadores y los accesos rápidos de cada usuario:

![Inicio](docs/capturas/1_inicio.png)

Listado con búsqueda, orden por columnas y paginado (aquí, las rutas ordenadas por calificación):

![Listado de rutas](docs/capturas/2_listado_rutas.png)

Formulario que llama a un procedimiento almacenado (compra de una credencial):

![Formulario](docs/capturas/3_formulario.png)

Reporte REP-06 con sus filtros y la descarga en PDF y CSV:

![Reporte](docs/capturas/4_reporte.png)

Formulario de modificar, que se abre con los datos actuales (aquí, un hito):

![Modificar](docs/capturas/5_modificar.png)

PDF de un reporte:

![PDF](docs/capturas/6_reporte_pdf.png)
