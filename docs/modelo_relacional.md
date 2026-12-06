# Modelo relacional de RutasVenezuela (sección 7.1)

> Tomado del documento de diseño de la primera entrega (sección 7.1). Es la base de `sql/01_tablas.sql`.

Cómo leerlo: cada viñeta es una tabla. Lo que va entre paréntesis son las columnas; la nota _(subrayado/clave: …)_ dice qué columnas forman la clave primaria (en el documento están subrayadas). Después del punto medio (·) van las claves foráneas (→ TABLA), los UNIQUE y los nulos. Todo es NOT NULL salvo que diga «nulo».

## 7.1 Traducción del esquema conceptual al modelo relacional

Convención: subrayado = clave primaria; las claves foráneas se indican después del punto medio con una flecha hacia la tabla a la que apuntan. Todo atributo es NOT NULL salvo que diga «nulo». Abreviaturas: clave_hito = (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito); doc = (tipo_documento, numero_documento); id_guia = (registro_turistico_nacional, codigo_licencia); clave_exp = (titulo_representativo, fecha_activacion).

Territorio e Hitos · Autor: Juan Arocha

- ESTADO (nombre_estado)  _(subrayado/clave: nombre_estado)_
- MUNICIPIO (nombre_estado, nombre_municipio) · nombre_estado → ESTADO  _(subrayado/clave: nombre_estado, nombre_municipio)_
- PARROQUIA (nombre_estado, nombre_municipio, nombre_parroquia) · → MUNICIPIO  _(subrayado/clave: nombre_estado, nombre_municipio, nombre_parroquia)_
- CATEGORIA (id_categoria, nombre)  _(subrayado/clave: id_categoria)_
- HITO (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion, altura_estructura (nulo), id_via, id_punto, id_evaluable, id_afectado) · → PARROQUIA; id_via → VIA; id_punto → PUNTO_ITINERARIO es nulo y UNIQUE; id_evaluable → ELEMENTO_EVALUABLE e id_afectado → ELEMENTO_AFECTADO son UNIQUE (categorías totales).  _(subrayado/clave: nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)_
- HITO_HORARIO (clave_hito, dia, hora_apertura, hora_cierre) · → HITO (horarios de visita, multivaluado compuesto; la clave impide dos horarios el mismo día)  _(subrayado/clave: clave_hito, dia)_
- HITO_CATEGORIA (clave_hito, id_categoria) · → HITO; → CATEGORIA  _(subrayado/clave: clave_hito, id_categoria)_
- EVENTO_TEMPORAL (id_evento, nombre, fecha_inicio, fecha_fin, clave_hito) · → HITO  _(subrayado/clave: id_evento)_
- PUNTO_ANCLAJE (id_anclaje, latitud, longitud, altitud_suelo, azimut, inclinacion, rotacion, id_recurso_3d, radio_activacion, escala_visualizacion, clave_hito) · → HITO  _(subrayado/clave: id_anclaje)_
Rutas y Movilidad · Autor: Giovanni Libertella

- VIA (id_via, nombre_tramo, tipo, condiciones_terreno, estado, elevacion_inicio, elevacion_fin, id_afectado) · id_afectado → ELEMENTO_AFECTADO, UNIQUE (categoría total)  _(subrayado/clave: id_via)_
- VIA_MODO (id_via, modo_recorrido) · → VIA (multivaluado)  _(subrayado/clave: id_via, modo_recorrido)_
- PARADA (codigo_terminal, nombre, modalidad_transporte, tarifa_basica, nivel_adecuacion, latitud, longitud, elevacion, hora_apertura, hora_cierre, estado_disponibilidad, frecuencia_promedio, capacidad_maxima_aforo, techo_marquesina, iluminacion_nocturna, taquilla, vigilancia, estacionamiento_transferencia, resguardo_bicicletas, id_punto) · id_punto → PUNTO_ITINERARIO, nulo y UNIQUE. Equipamiento y horario oficial quedan planarizados.  _(subrayado/clave: codigo_terminal)_
- PARADA_HITO (codigo_terminal, clave_hito) · → PARADA; → HITO  _(subrayado/clave: codigo_terminal, clave_hito)_
- PARADA_VIA (codigo_terminal, id_via) · → PARADA; → VIA (ubicada en)  _(subrayado/clave: codigo_terminal, id_via)_
- PUNTO_ITINERARIO (id_punto) · clave sustituta de la categoría Hito ∪ Parada  _(subrayado/clave: id_punto)_
- RUTA_TURISTICA (id_ruta, duracion_estimada, mejor_horario_inicio, nivel_dificultad, id_evaluable) · clave sustituta de la categoría; id_evaluable → ELEMENTO_EVALUABLE, UNIQUE (categoría total)  _(subrayado/clave: id_ruta)_
- RUTA_FIJA (nombre_estado, nombre_municipio, nombre_ruta, id_ruta) · → MUNICIPIO; id_ruta → RUTA_TURISTICA, UNIQUE  _(subrayado/clave: nombre_estado, nombre_municipio, nombre_ruta)_
- RUTA_DINAMICA (doc, nombre_estado, nombre_municipio, nombre_ruta, id_ruta) · doc → VISITANTE; → MUNICIPIO; id_ruta → RUTA_TURISTICA, UNIQUE  _(subrayado/clave: doc, nombre_estado, nombre_municipio, nombre_ruta)_
- RUTA_DINAMICA_PREFERENCIA (doc, nombre_estado, nombre_municipio, nombre_ruta, preferencia) · → RUTA_DINAMICA (multivaluado)  _(subrayado/clave: doc, nombre_estado, nombre_municipio, nombre_ruta, preferencia)_
- SECUENCIA (id_ruta, id_punto, secuencia_numerica, tiempo_desde_anterior, distancia) · → RUTA_TURISTICA; → PUNTO_ITINERARIO; (id_ruta, secuencia_numerica) UNIQUE  _(subrayado/clave: id_ruta, id_punto)_
- ADSCRIPCION (id_ruta, id_guia) · → RUTA_TURISTICA; → GUIA  _(subrayado/clave: id_ruta, id_guia)_
- RUTA_CATEGORIA (id_ruta, id_categoria) · → RUTA_TURISTICA; → CATEGORIA (clasificada en)  _(subrayado/clave: id_ruta, id_categoria)_
Usuarios y Comercio · Autor: Luis Godoy

- USUARIO (id_usuario, contrasena) · clave sustituta de la categoría  _(subrayado/clave: id_usuario)_
- VISITANTE (tipo_documento, numero_documento, nombres, apellidos, pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, id_usuario) · → USUARIO, UNIQUE  _(subrayado/clave: tipo_documento, numero_documento)_
- VISITANTE_ACCESIBILIDAD (doc, especificacion) · → VISITANTE (multivaluado)  _(subrayado/clave: doc, especificacion)_
- GUIA (registro_turistico_nacional, codigo_licencia, acreditacion_oficial, anios_trayectoria, tarifa_horaria, zona_geografica_asignada, id_usuario, id_validador) · id_usuario → USUARIO, UNIQUE; id_validador → VALIDADOR, nulo y UNIQUE  _(subrayado/clave: registro_turistico_nacional, codigo_licencia)_
- GUIA_IDIOMA (id_guia, idioma) y GUIA_ESPECIALIDAD (id_guia, especialidad) · → GUIA (multivaluados)  _(subrayado/clave: id_guia, idioma, id_guia, especialidad)_
- COMERCIO (rif, razon_social, categoria_comercial, aforo_personas, numero_permiso_sanitario, hora_apertura, hora_cierre, cuenta_bancaria_institucional, latitud, longitud, elevacion, id_usuario, id_validador) · razon_social UNIQUE; id_usuario → USUARIO, UNIQUE; id_validador → VALIDADOR, nulo y UNIQUE  _(subrayado/clave: rif)_
- INSTITUCION (rif, denominacion_oficial, nivel_territorial_competencia, nombre_funcionario, decreto_adscripcion, id_usuario) · denominacion_oficial UNIQUE; id_usuario → USUARIO, UNIQUE  _(subrayado/clave: rif)_
- ADMINISTRADOR (usuario, nombre, id_usuario) · → USUARIO, UNIQUE  _(subrayado/clave: usuario)_
- VALIDADOR (id_validador) · clave sustituta de la categoría Guía ∪ Comercio  _(subrayado/clave: id_validador)_
- SERVICIO (nombre_servicio, tipologia, rif_comercio) · rif_comercio → COMERCIO (ofrece). La clave nombre_servicio se justifica en 5.3.  _(subrayado/clave: nombre_servicio)_
- EXPERIENCIA (titulo_representativo, fecha_activacion, descripcion, precio_total, cupo_maximo, porcentaje_descuento, fecha_vencimiento, codigo_promocional (nulo), rif_comercio, id_guia, id_ruta) · rif_comercio → COMERCIO (promueve); id_guia → GUIA (dirigido); id_ruta → RUTA_TURISTICA (transcurre)  _(subrayado/clave: titulo_representativo, fecha_activacion)_
- EXPERIENCIA_HITO (clave_exp, clave_hito) y EXPERIENCIA_SERVICIO (clave_exp, nombre_servicio) · → EXPERIENCIA; → HITO / SERVICIO  _(subrayado/clave: clave_exp, clave_hito, clave_exp, nombre_servicio)_
- CREDENCIAL (codigo_verificacion, fecha_hora_programada, monto_abonado, cantidad_beneficiarios, estado_pase, fecha_hora_canje (nulo), doc, id_validador (nulo), clave_hito (nulo), nombre_servicio (nulo)) · doc → VISITANTE (adquirido); id_validador → VALIDADOR (validado); clave_hito → HITO (da acceso); nombre_servicio → SERVICIO (reserva)  _(subrayado/clave: codigo_verificacion)_
Comunidad y Monitoreo · Autores: Juan Arocha, Giovanni Libertella y Luis Godoy

- RECORRIDO (doc, fecha_inicio, fecha_fin (nulo), completado, id_ruta) · doc → VISITANTE (realiza; débil de Visitante); id_ruta → RUTA_TURISTICA (recorre)  _(subrayado/clave: doc, fecha_inicio)_
- VISITA (doc, fecha_hora, clave_hito) · doc → VISITANTE (registra; débil de Visitante); clave_hito → HITO (ocurre en)  _(subrayado/clave: doc, fecha_hora)_
- ELEMENTO_EVALUABLE (id_evaluable) · clave sustituta de la categoría Hito ∪ Ruta Turística  _(subrayado/clave: id_evaluable)_
- EVALUACION (codigo_resena, calificacion, indice_seguridad_percibida, fecha_emision, opinion_textual, marca_verificacion (derivado), doc, id_evaluable) · doc → VISITANTE (emitida); id_evaluable → ELEMENTO_EVALUABLE (evalúa)  _(subrayado/clave: codigo_resena)_
- ELEMENTO_AFECTADO (id_afectado) · clave sustituta de la categoría Hito ∪ Vía  _(subrayado/clave: id_afectado)_
- INCIDENCIA (numero_reporte, fecha_hora_deteccion, fecha_estimada_resolucion, narrativa, estado_operativo, estado_verificacion, nivel_severidad, fecha_prorroga (nulo), justificacion_prorroga (nulo), id_afectado, id_usuario_genera, rif_valida (nulo), rif_cierra (nulo), fecha_cierre (nulo)) · id_afectado → ELEMENTO_AFECTADO (afecta); id_usuario_genera → USUARIO (generada); rif_valida → INSTITUCION (validada); rif_cierra → INSTITUCION (cierra)  _(subrayado/clave: numero_reporte)_
Innovaciones · Autores: Juan Arocha, Giovanni Libertella y Luis Godoy (cada uno la suya)

- NIVEL (nombre_nivel, minimo_rutas, minimo_hitos, porcentaje_descuento) y ALCANZA (doc, nombre_nivel, fecha) · Juan Arocha  _(subrayado/clave: nombre_nivel, doc, nombre_nivel)_
- COLECCION (nombre_coleccion, descripcion, insignia, rif_institucion) · rif_institucion → INSTITUCION (diseña); CONTIENE (nombre_coleccion, clave_hito); COMPLETA (doc, nombre_coleccion, fecha) · Giovanni Libertella  _(subrayado/clave: nombre_coleccion, nombre_coleccion, clave_hito, doc, nombre_coleccion)_
- SIGUE (doc, id_ruta, fecha_suscripcion) y NOTIFICACION (id_notificacion, fecha_hora, mensaje, leida, doc, numero_reporte) · doc → VISITANTE (recibe); numero_reporte → INCIDENCIA (sobre) · Luis Godoy  _(subrayado/clave: doc, id_ruta, id_notificacion)_
