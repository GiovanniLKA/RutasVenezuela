# Restricciones de RutasVenezuela (secciones 6 y 7.2)

> Tomado del documento de diseño de la primera entrega (secciones 6 y 7.2). Cómo se implementó cada una: ver `docs/LEEME.md`.

Contenido: 6.1.1 restricciones de dominio (solo lenguaje natural, acuerdo con la profesora); 6.1.2 restricciones explícitas R1–R20 en lenguaje natural; 6.2 las mismas R1–R20 en LPO sobre el ERE; 7.2 T1–T15 (implícitas de la traducción) y R1–R20 en LPO sobre las tablas. La numeración D1–D18 (dominios) y R1–R20 sigue el orden del documento; es la misma que usan los nombres de las restricciones en los scripts (`DOM_...`, `EXP_..._R_n`).

# 6. Restricciones Explícitas del ERE

## 6.1 Lenguaje Natural

Según lo acordado con la profesora, las restricciones de dominio se escriben solo en lenguaje natural (6.1.1). Las demás restricciones explícitas se escriben en lenguaje natural y en LPO (6.1.2 y 6.2).

6.1.1 Restricciones de dominio (solo lenguaje natural)

- **D1.** La latitud de todo hito, parada de transporte, punto de anclaje y comercio está entre −90 y 90, y su longitud entre −180 y 180. Todas las coordenadas, elevaciones y altitudes son números decimales.
- **D2.** El estado operativo de un hito es disponible, en restauración, clausurado temporalmente o cerrado permanentemente.
- **D3.** El estado de disponibilidad de una parada es activa, en mantenimiento o fuera de servicio. Su frecuencia promedio (en minutos) es mayor que 0 y su tarifa básica no es negativa.
- **D4.** El cupo máximo de una experiencia es de al menos una persona. Su porcentaje de descuento está entre 0 y 100 y su precio total es mayor que 0.
- **D5.** El estado operativo de una incidencia es activo o resuelto, su estado de verificación es preliminar o confirmado y su nivel de severidad es bajo, medio o crítico.
- **D6.** La calificación y el índice de seguridad percibida de una evaluación están entre 1 y 5.
- **D7.** El estado del pase de una credencial digital es emitido, canjeado, cancelado o vencido. Su cantidad de beneficiarios es al menos 1 y su monto abonado no es negativo.
- **D8.** Los años de trayectoria de un guía no son negativos y su tarifa horaria es mayor que 0.
- **D9.** El azimut está entre 0 y 360 grados, la inclinación entre −90 y 90 y la rotación entre −180 y 180; la altitud respecto al suelo y la altura en la estructura no son negativas; el radio de activación y la escala de visualización son mayores que 0.
- **D10.** El tipo de documento de un visitante es cédula o pasaporte, y su grupo sanguíneo es A+, A−, B+, B−, AB+, AB−, O+ u O−.
- **D11.** El nivel territorial de competencia de una institución es nacional, estadal, municipal o parroquial.
- **D12.** El nivel de dificultad de una ruta es bajo, medio o alto.
- **D13.** La modalidad de transporte de una parada es metro, autobús, embarcadero lacustre, embarcadero costero o transporte por cable.
- **D14.** El tipo de una vía es calle, avenida, bulevar, caminería, sendero, escalinata o puente, y su estado es habilitada, cierre parcial o cierre total.
- **D15.** Los modos de recorrido permitidos de una vía y las preferencias de transporte de una ruta dinámica son a pie, bicicleta, transporte público o vehículo adaptado.
- **D16.** El día de un horario de visita es un día de la semana (lunes a domingo).
- **D17.** El aforo de un comercio y la capacidad máxima de aforo de una parada son mayores que 0; la secuencia numérica es al menos 1, y el tiempo desde anterior y la distancia no son negativos.
- **D18.** Libre acceso, completado, leída y los seis elementos del equipamiento de una parada son verdadero o falso.
- **D19.** Los mínimos de rutas completadas y de hitos visitados de un nivel no son negativos, y su porcentaje de descuento está entre 0 y 100 (agregada en la segunda entrega al revisar la implementación).
6.1.2 Restricciones explícitas (lenguaje natural y LPO)

- **R1.** La fecha de vencimiento de una experiencia es posterior a su fecha de activación.
- **R2.** Los hitos que incluye una experiencia forman parte de la secuencia de la ruta sobre la cual transcurre.
- **R3.** Toda experiencia incluye al menos un hito o un servicio.
- **R4.** Los números de secuencia de los puntos de itinerario de una ruta son consecutivos, empiezan en 1 y no se repiten dentro de la misma ruta.
- **R5.** Si el primer punto de la secuencia de una ruta es un hito, está en el municipio de origen de la ruta (que el primero y el último sean distintos ya lo garantiza el ERE, porque un punto no se repite en la misma ruta).
- **R6.** Una parada de transporte no puede ofrecerse como opción de transbordo si todas las vías a las que está asociada tienen un cierre total por mantenimiento.
- **R7.** En el horario oficial de una parada, en el horario comercial de un comercio y en cada horario de visita de un hito, la hora de apertura es anterior a la de cierre; un hito tiene a lo más un horario de visita por día.
- **R8.** La fecha estimada de resolución de una incidencia no es anterior a su fecha y hora de detección. Si tiene fecha de prórroga, esta es posterior a la fecha estimada de resolución y tiene justificación.
- **R9.** Una incidencia solo puede ser generada por un visitante, un guía o una institución pública (no por un comercio ni por el administrador).
- **R10.** Una incidencia generada por un visitante o un guía se registra en estado preliminar y solo pasa a confirmada cuando una institución pública la valida y ratifica su nivel de severidad.
- **R11.** Una incidencia permanece activa solo mientras no se haya superado su fecha estimada de resolución o su prórroga justificada. Su cierre lo ejecuta y valida exclusivamente una institución pública, y toda incidencia resuelta tiene ese cierre.
- **R12.** Un visitante emite a lo más una evaluación de cada ruta y de cada hito.
- **R13.** Toda credencial digital da acceso a un hito o reserva un servicio: exactamente uno de los dos.
- **R14.** Una credencial digital se canjea una única vez, la valida un guía o un comercio que queda registrado, y el canje ocurre en la fecha programada y dentro del horario: si es de un hito, en su horario de visita de ese día (si el hito es de libre acceso basta con la fecha); si es de un servicio, en el horario comercial del comercio que lo ofrece.
- **R15.** La fecha de fin de un evento temporal no es anterior a su fecha de inicio.
- **R16.** Si una incidencia fue validada, la cierra la misma institución que la validó; si la generó una institución, la cierra esa misma institución.
- **R17.** Una incidencia generada por una institución pública nace confirmada.
- **R18.** Un hito de libre acceso no tiene horarios de visita, y un hito que no es de libre acceso tiene al menos uno.
- **R19.** Un recorrido completado tiene fecha de fin, y la fecha de fin de un recorrido es posterior a su fecha de inicio. La fecha de cierre de una incidencia no es anterior a su fecha y hora de detección.
- **R20.** El primer punto de la secuencia de una ruta tiene tiempo desde anterior y distancia iguales a 0.

## 6.2 Lógica de Primer Orden (LPO)

Notación del curso: Entidad(x) indica que x es una entidad de ese tipo; r[E] es la entidad E que participa en la instancia r de una relación; el punto da un atributo. Los nombres de relación de varias palabras se escriben con guion bajo (por ejemplo, ubicada_en). ∅ es el conjunto vacío; fecha(t), hora(t) y díaSemana(t) dan la fecha, la hora y el día de la semana de un valor fecha-hora t; ∃¹ significa «a lo más uno».

R1 · Vencimiento posterior a la activación.

(∀e | Experiencia(e) : e.fecha_vencimiento > e.fecha_activación)

R2 · Los hitos de una experiencia están en la ruta sobre la que transcurre.

(∀i,t | incluye(i) ∧ transcurre(t) ∧ i[Experiencia] = t[Experiencia] : (∃s | secuencia(s) : s[Ruta Turística] = t[Ruta Turística] ∧ s[Punto de Itinerario] = i[Hito]))

R3 · Toda experiencia incluye al menos un hito o un servicio.

(∀e | Experiencia(e) : (∃i | incluye(i) : i[Experiencia] = e) ∨ (∃j | incluye_servicio(j) : j[Experiencia] = e))

R4 · Secuencia sin repetidos, consecutiva y desde 1.

¬(∃s1,s2 | secuencia(s1) ∧ secuencia(s2) ∧ s1 ≠ s2 ∧ s1[Ruta Turística] = s2[Ruta Turística] : s1.secuencia_numérica = s2.secuencia_numérica)

(∀s | secuencia(s) : s.secuencia_numérica ≥ 1 ∧ (s.secuencia_numérica = 1 ∨ (∃t | secuencia(t) ∧ t[Ruta Turística] = s[Ruta Turística] : t.secuencia_numérica = s.secuencia_numérica − 1)))

R5 · Si el primer punto es un hito, está en el municipio de origen de la ruta.

(∀s,u,q | secuencia(s) ∧ s.secuencia_numérica = 1 ∧ se_ubica(u) ∧ u[Hito] = s[Punto de Itinerario] ∧ pertenece(q) ∧ q[Parroquia] = u[Parroquia] : (∃o | se_origina_en(o) ∧ o[Ruta Fija] = s[Ruta Turística] : o[Municipio] = q[Municipio]) ∨ (∃c | crea(c) ∧ c[Ruta Dinámica] = s[Ruta Turística] : c[Municipio] = q[Municipio]))

R6 · No hay transbordo en una parada cuyas vías están todas en cierre total.

(∀p | Parada_de_Transporte(p) ∧ ¬(∃u | ubicada_en(u) ∧ u[Parada de Transporte] = p : u[Vía].estado ≠ «cierre total») : p.estado_disponibilidad ≠ «activa»)

R7 · Apertura antes del cierre y un horario de visita por día.

(∀p | Parada_de_Transporte(p) : p.horario_oficial.hora_apertura < p.horario_oficial.hora_cierre) ∧ (∀c | Comercio(c) : c.horario_comercial.hora_apertura < c.horario_comercial.hora_cierre) ∧ (∀h | Hito(h) : (∀y | y ∈ h.horarios_de_visita : y.hora_apertura < y.hora_cierre ∧ (∃¹ z | z ∈ h.horarios_de_visita : z.día = y.día)))

R8 · Fechas de la incidencia y prórroga justificada.

(∀i | Incidencia(i) : i.fecha_estimada_resolución ≥ i.fecha_hora_detección ∧ (i.fecha_prórroga = nulo ∨ (i.fecha_prórroga > i.fecha_estimada_resolución ∧ i.justificación_prórroga ≠ nulo)))

R9 · Quién puede generar una incidencia.

(∀g | generada(g) : Visitante(g[Usuario]) ∨ Guía(g[Usuario]) ∨ Institución_Pública(g[Usuario]))

R10 · Una incidencia de visitante o guía solo se confirma si una institución la valida.

(∀g | generada(g) ∧ (Visitante(g[Usuario]) ∨ Guía(g[Usuario])) : g[Incidencia].estado_verificación = «confirmado» ↔ (∃v | validada(v) : v[Incidencia] = g[Incidencia]))

R11 · Vigencia y cierre de la incidencia.

(∀i | Incidencia(i) : (i.estado_operativo = «resuelto» ↔ (∃c | cierra(c) : c[Incidencia] = i)) ∧ (i.estado_operativo = «activo» → (hoy ≤ i.fecha_estimada_resolución ∨ (i.fecha_prórroga ≠ nulo ∧ hoy ≤ i.fecha_prórroga))))

R12 · Una evaluación por visitante y por ruta o hito.

¬(∃m1,m2,v1,v2 | emitida(m1) ∧ emitida(m2) ∧ evalúa(v1) ∧ evalúa(v2) ∧ m1[Evaluación] = v1[Evaluación] ∧ m2[Evaluación] = v2[Evaluación] ∧ m1[Evaluación] ≠ m2[Evaluación] : m1[Visitante] = m2[Visitante] ∧ v1[Elemento Evaluable] = v2[Elemento Evaluable])

R13 · Una credencial es de un hito o de un servicio, no de ambos.

(∀c | Credencial_Digital(c) : (∃a | da_acceso(a) : a[Credencial Digital] = c) ∨ (∃r | reserva(r) : r[Credencial Digital] = c))

¬(∃c | Credencial_Digital(c) : (∃a | da_acceso(a) : a[Credencial Digital] = c) ∧ (∃r | reserva(r) : r[Credencial Digital] = c))

R14 · Canje único, en la fecha programada y dentro del horario del hito o del comercio.

(∀c | Credencial_Digital(c) : (c.estado_pase = «canjeado» ↔ c.fecha_hora_canje ≠ nulo) ∧ (c.estado_pase = «canjeado» ↔ (∃v | validado(v) : v[Credencial Digital] = c)) ∧ (c.fecha_hora_canje = nulo ∨ fecha(c.fecha_hora_canje) = fecha(c.fecha_hora_programada)))

(∀a | da_acceso(a) ∧ a[Credencial Digital].fecha_hora_canje ≠ nulo ∧ a[Hito].libre_acceso = falso : (∃y | y ∈ a[Hito].horarios_de_visita : y.día = díaSemana(a[Credencial Digital].fecha_hora_canje) ∧ y.hora_apertura ≤ hora(a[Credencial Digital].fecha_hora_canje) ∧ hora(a[Credencial Digital].fecha_hora_canje) ≤ y.hora_cierre))

(∀r,o | reserva(r) ∧ ofrece(o) ∧ o[Servicio] = r[Servicio] ∧ r[Credencial Digital].fecha_hora_canje ≠ nulo : o[Comercio / Aliado].horario_comercial.hora_apertura ≤ hora(r[Credencial Digital].fecha_hora_canje) ∧ hora(r[Credencial Digital].fecha_hora_canje) ≤ o[Comercio / Aliado].horario_comercial.hora_cierre)

R15 · Fin del evento no anterior al inicio.

(∀e | Evento_Temporal(e) : e.fecha_fin ≥ e.fecha_inicio)

R16 · La institución que cierra es la responsable.

(∀c | cierra(c) : (∃v | validada(v) ∧ v[Incidencia] = c[Incidencia] : v[Institución Pública] = c[Institución Pública]) ∨ (∃g | generada(g) ∧ g[Incidencia] = c[Incidencia] : g[Usuario] = c[Institución Pública]))

R17 · Una incidencia generada por una institución nace confirmada.

(∀g | generada(g) ∧ Institución_Pública(g[Usuario]) : g[Incidencia].estado_verificación = «confirmado»)

R18 · Libre acceso si y solo si no hay horarios de visita.

(∀h | Hito(h) : h.libre_acceso = verdadero ↔ h.horarios_de_visita = ∅)

R19 · Fechas del recorrido y del cierre en orden.

(∀r | Recorrido(r) : (r.completado → r.fecha_fin ≠ nulo) ∧ (r.fecha_fin = nulo ∨ r.fecha_fin > r.fecha_inicio)) ∧ (∀c | cierra(c) : c.fecha_cierre ≥ c[Incidencia].fecha_hora_detección)

R20 · El primer punto de una ruta no tiene traslado previo.

(∀s | secuencia(s) ∧ s.secuencia_numérica = 1 : s.tiempo_desde_anterior = 0 ∧ s.distancia = 0)

## 7.2 Restricciones explícitas del modelo lógico en LN y LPO

Las restricciones de dominio de 6.1.1 se mantienen igual (solo lenguaje natural). Abajo van primero las que aparecen al traducir (T1 a T15) y después R1 a R20 escritas sobre las tablas. Autores: cada integrante las de su módulo según la matriz 4.1; las de las innovaciones, su autor.

T1 · Todo estado tiene al menos un municipio. (T2: igual para municipio y parroquia.)

(∀x | x ∈ ESTADO : (∃y | y ∈ MUNICIPIO : y.nombre_estado = x.nombre_estado))

T3 · Todo hito tiene al menos una categoría. (T4: toda categoría tiene al menos un hito.)

(∀x | x ∈ HITO : (∃y | y ∈ HITO_CATEGORIA : y.clave_hito = x.clave_hito))

T5 · Toda ruta tiene al menos dos puntos en su secuencia.

(∀x | x ∈ RUTA_TURISTICA : (∃₂ y | y ∈ SECUENCIA : y.id_ruta = x.id_ruta))

T6 · Toda colección contiene al menos dos hitos (Giovanni Libertella).

(∀x | x ∈ COLECCION : (∃₂ y | y ∈ CONTIENE : y.nombre_coleccion = x.nombre_coleccion))

T7 · Cada punto de itinerario es un hito o una parada, no ambos. T8 a T11 son análogas: cada id_ruta está en RUTA_FIJA o en RUTA_DINAMICA; cada id_validador en GUIA o en COMERCIO; cada id_evaluable en HITO o en RUTA_TURISTICA; cada id_afectado en HITO o en VIA.

(∀x | x ∈ PUNTO_ITINERARIO : (∃y | y ∈ HITO : y.id_punto = x.id_punto) ∨ (∃z | z ∈ PARADA : z.id_punto = x.id_punto))

¬(∃x | x ∈ PUNTO_ITINERARIO : (∃y | y ∈ HITO : y.id_punto = x.id_punto) ∧ (∃z | z ∈ PARADA : z.id_punto = x.id_punto))

T12 · Cada usuario es exactamente uno de los cinco actores. Se muestra la cobertura; la exclusión se escribe igual que en T7 para cada par de tablas.

(∀x | x ∈ USUARIO : (∃a | a ∈ VISITANTE : a.id_usuario = x.id_usuario) ∨ (∃g | g ∈ GUIA : g.id_usuario = x.id_usuario) ∨ (∃c | c ∈ COMERCIO : c.id_usuario = x.id_usuario) ∨ (∃t | t ∈ INSTITUCION : t.id_usuario = x.id_usuario) ∨ (∃d | d ∈ ADMINISTRADOR : d.id_usuario = x.id_usuario))

T13 · En INCIDENCIA, rif_cierra y fecha_cierre son ambos nulos o ambos no nulos; en CREDENCIAL, los atributos de clave_hito son todos nulos o todos no nulos.

(∀i | i ∈ INCIDENCIA : i.rif_cierra = nulo ↔ i.fecha_cierre = nulo)

T14 · Toda parada está ubicada en al menos una vía.

(∀x | x ∈ PARADA : (∃y | y ∈ PARADA_VIA : y.codigo_terminal = x.codigo_terminal))

T15 · Toda ruta tiene al menos una categoría.

(∀x | x ∈ RUTA_TURISTICA : (∃y | y ∈ RUTA_CATEGORIA : y.id_ruta = x.id_ruta))

R1 a R20 sobre las tablas (mismo significado que en 6.1.2; R4 «sin repetidos» ya lo garantiza el UNIQUE de SECUENCIA).

R1: (∀x | x ∈ EXPERIENCIA : x.fecha_vencimiento > x.fecha_activacion)

R2: (∀i,e | i ∈ EXPERIENCIA_HITO ∧ e ∈ EXPERIENCIA ∧ e.clave_exp = i.clave_exp : (∃h,s | h ∈ HITO ∧ s ∈ SECUENCIA ∧ h.clave_hito = i.clave_hito : s.id_punto = h.id_punto ∧ s.id_ruta = e.id_ruta))

R3: (∀e | e ∈ EXPERIENCIA : (∃i | i ∈ EXPERIENCIA_HITO : i.clave_exp = e.clave_exp) ∨ (∃j | j ∈ EXPERIENCIA_SERVICIO : j.clave_exp = e.clave_exp))

R4: (∀s | s ∈ SECUENCIA : s.secuencia_numerica ≥ 1 ∧ (s.secuencia_numerica = 1 ∨ (∃t | t ∈ SECUENCIA ∧ t.id_ruta = s.id_ruta : t.secuencia_numerica = s.secuencia_numerica − 1)))

R5: (∀s,h | s ∈ SECUENCIA ∧ h ∈ HITO ∧ s.secuencia_numerica = 1 ∧ h.id_punto = s.id_punto : (∃f | f ∈ RUTA_FIJA ∧ f.id_ruta = s.id_ruta : f.nombre_estado = h.nombre_estado ∧ f.nombre_municipio = h.nombre_municipio) ∨ (∃d | d ∈ RUTA_DINAMICA ∧ d.id_ruta = s.id_ruta : d.nombre_estado = h.nombre_estado ∧ d.nombre_municipio = h.nombre_municipio))

R6: (∀p | p ∈ PARADA ∧ ¬(∃u,v | u ∈ PARADA_VIA ∧ v ∈ VIA ∧ u.codigo_terminal = p.codigo_terminal ∧ v.id_via = u.id_via : v.estado ≠ «cierre total») : p.estado_disponibilidad ≠ «activa»)

R7: (∀p | p ∈ PARADA : p.hora_apertura < p.hora_cierre) ∧ (∀c | c ∈ COMERCIO : c.hora_apertura < c.hora_cierre) ∧ (∀y | y ∈ HITO_HORARIO : y.hora_apertura < y.hora_cierre); «un horario por día» lo garantiza la clave de HITO_HORARIO.

R8: (∀i | i ∈ INCIDENCIA : i.fecha_estimada_resolucion ≥ i.fecha_hora_deteccion ∧ (i.fecha_prorroga = nulo ∨ (i.fecha_prorroga > i.fecha_estimada_resolucion ∧ i.justificacion_prorroga ≠ nulo)))

R9: (∀i | i ∈ INCIDENCIA : (∃a | a ∈ VISITANTE : a.id_usuario = i.id_usuario_genera) ∨ (∃g | g ∈ GUIA : g.id_usuario = i.id_usuario_genera) ∨ (∃t | t ∈ INSTITUCION : t.id_usuario = i.id_usuario_genera))

R10: (∀i | i ∈ INCIDENCIA ∧ ((∃a | a ∈ VISITANTE : a.id_usuario = i.id_usuario_genera) ∨ (∃g | g ∈ GUIA : g.id_usuario = i.id_usuario_genera)) : i.estado_verificacion = «confirmado» ↔ i.rif_valida ≠ nulo)

R11: (∀i | i ∈ INCIDENCIA : (i.estado_operativo = «resuelto» ↔ i.rif_cierra ≠ nulo) ∧ (i.estado_operativo = «activo» → (hoy ≤ i.fecha_estimada_resolucion ∨ (i.fecha_prorroga ≠ nulo ∧ hoy ≤ i.fecha_prorroga))))

R12: ¬(∃e1,e2 | e1 ∈ EVALUACION ∧ e2 ∈ EVALUACION ∧ e1.codigo_resena ≠ e2.codigo_resena : e1.doc = e2.doc ∧ e1.id_evaluable = e2.id_evaluable)

R13: (∀c | c ∈ CREDENCIAL : (c.clave_hito ≠ nulo ∨ c.nombre_servicio ≠ nulo) ∧ ¬(c.clave_hito ≠ nulo ∧ c.nombre_servicio ≠ nulo))

R14: (∀c | c ∈ CREDENCIAL : (c.estado_pase = «canjeado» ↔ c.fecha_hora_canje ≠ nulo) ∧ (c.estado_pase = «canjeado» ↔ c.id_validador ≠ nulo) ∧ (c.fecha_hora_canje = nulo ∨ fecha(c.fecha_hora_canje) = fecha(c.fecha_hora_programada)))

R14 (horario del hito): (∀c,h | c ∈ CREDENCIAL ∧ h ∈ HITO ∧ c.clave_hito = h.clave_hito ∧ c.fecha_hora_canje ≠ nulo ∧ h.libre_acceso = falso : (∃y | y ∈ HITO_HORARIO ∧ y.clave_hito = h.clave_hito ∧ y.dia = díaSemana(c.fecha_hora_canje) : y.hora_apertura ≤ hora(c.fecha_hora_canje) ∧ hora(c.fecha_hora_canje) ≤ y.hora_cierre))

R14 (horario del comercio): (∀c,s,m | c ∈ CREDENCIAL ∧ s ∈ SERVICIO ∧ m ∈ COMERCIO ∧ c.nombre_servicio = s.nombre_servicio ∧ s.rif_comercio = m.rif ∧ c.fecha_hora_canje ≠ nulo : m.hora_apertura ≤ hora(c.fecha_hora_canje) ∧ hora(c.fecha_hora_canje) ≤ m.hora_cierre)

R15: (∀e | e ∈ EVENTO_TEMPORAL : e.fecha_fin ≥ e.fecha_inicio)

R16: (∀i | i ∈ INCIDENCIA ∧ i.rif_cierra ≠ nulo : (i.rif_valida ≠ nulo ∧ i.rif_cierra = i.rif_valida) ∨ (i.rif_valida = nulo ∧ (∃t | t ∈ INSTITUCION ∧ t.id_usuario = i.id_usuario_genera : t.rif = i.rif_cierra)))

R17: (∀i,t | i ∈ INCIDENCIA ∧ t ∈ INSTITUCION ∧ t.id_usuario = i.id_usuario_genera : i.estado_verificacion = «confirmado»)

R18: (∀h | h ∈ HITO : h.libre_acceso = verdadero ↔ ¬(∃y | y ∈ HITO_HORARIO : y.clave_hito = h.clave_hito))

R19: (∀r | r ∈ RECORRIDO : (r.completado → r.fecha_fin ≠ nulo) ∧ (r.fecha_fin = nulo ∨ r.fecha_fin > r.fecha_inicio)) ∧ (∀i | i ∈ INCIDENCIA ∧ i.fecha_cierre ≠ nulo : i.fecha_cierre ≥ i.fecha_hora_deteccion)

R20: (∀s | s ∈ SECUENCIA ∧ s.secuencia_numerica = 1 : s.tiempo_desde_anterior = 0 ∧ s.distancia = 0)
