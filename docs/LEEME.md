# Documentación del diseño

Material de la primera entrega (diseño) en el que se basa la implementación:

| Archivo | Contenido |
|---|---|
| `ERE.png` | Diagrama entidad-relación extendido |
| `modelo_relacional.md` | Las tablas del modelo relacional (sección 7.1 del documento de diseño) |
| `restricciones.md` | Dominios (D1–D18), restricciones explícitas (R1–R20) y de la traducción (T1–T15), en lenguaje natural y lógica de primer orden |

## Dónde quedó implementada cada restricción

| Restricción | Cómo | Script |
|---|---|---|
| D1–D18 (dominios) | `CHECK` con nombre `DOM_<tabla>__<columna>` | `01_tablas.sql` |
| R1, R7, R8, R11, R13, R14 (en parte), R15, R19, R20, T13 | `CHECK` agregado con `ALTER TABLE`, nombre `EXP_<tabla>_R_<n>` | `01_tablas.sql` |
| R12 | `UNIQUE` (`AK_EVALUACION`) | `01_tablas.sql` |
| R2, R5, R6, R9, R10, R14 (horario), R16, R17 | Triggers `BEFORE` | `02_triggers.sql` |
| R3, R4, R18, T1–T5, T14, T15 | Triggers diferidos (se revisan al confirmar la transacción) | `02_triggers.sql` |
| T6 | Trigger diferido | `03_innovaciones.sql` |
| T7–T12 | Trigger `tg_exclusivo` (un id no puede estar en dos tablas de la misma categoría) | `02_triggers.sql` |
| R11 (parte que depende de la fecha) | `fn_incidencias_vencidas` y la tarea diaria `sp_tareas_diarias` | `06_consultas.sql`, `04_procedimientos.sql` |
| Atributo derivado `marca_verificacion` | Trigger `tg_evaluacion_marca` | `02_triggers.sql` |

Cada una tiene su prueba en `sql/11_pruebas.sql`.
