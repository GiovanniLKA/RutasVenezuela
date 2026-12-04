-- RutasVenezuela - datos de prueba
-- Todo se carga con los mismos procedimientos que usa la app (nada de INSERT sueltos),
-- asi se prueba de una vez que las reglas y los triggers dejan insertar datos correctos.
-- Al final hay una consulta que cuenta las filas de cada tabla: ninguna debe quedar en 0.
-- Contrasena de todos los usuarios de prueba: clave123 (administrador: admin123).


-- Funciones de ayuda solo para esta carga (se borran al final).
-- CALL no acepta subconsultas en los argumentos, pero si llamadas a funciones.
CREATE FUNCTION dato_hito(p_nombre VARCHAR) RETURNS INTEGER AS $$
    SELECT id_evaluable FROM hito WHERE nombre_hito = p_nombre;
$$ LANGUAGE sql;
CREATE FUNCTION dato_punto_hito(p_nombre VARCHAR) RETURNS INTEGER AS $$
    SELECT id_punto FROM hito WHERE nombre_hito = p_nombre;
$$ LANGUAGE sql;
CREATE FUNCTION dato_punto_parada(p_codigo VARCHAR) RETURNS INTEGER AS $$
    SELECT id_punto FROM parada WHERE codigo_terminal = p_codigo;
$$ LANGUAGE sql;
CREATE FUNCTION dato_ruta(p_nombre VARCHAR) RETURNS INTEGER AS $$
    SELECT id_ruta FROM ruta_fija WHERE nombre_ruta = p_nombre
    UNION ALL
    SELECT id_ruta FROM ruta_dinamica WHERE nombre_ruta = p_nombre;
$$ LANGUAGE sql;
CREATE FUNCTION dato_evaluable_ruta(p_nombre VARCHAR) RETURNS INTEGER AS $$
    SELECT id_evaluable FROM ruta_turistica WHERE id_ruta = dato_ruta(p_nombre);
$$ LANGUAGE sql;
CREATE FUNCTION dato_categoria(p_nombre VARCHAR) RETURNS INTEGER AS $$
    SELECT id_categoria FROM categoria WHERE nombre = p_nombre;
$$ LANGUAGE sql;
CREATE FUNCTION dato_via(p_tramo VARCHAR) RETURNS INTEGER AS $$
    SELECT id_via FROM via WHERE nombre_tramo = p_tramo;
$$ LANGUAGE sql;
CREATE FUNCTION dato_afectado_hito(p_nombre VARCHAR) RETURNS INTEGER AS $$
    SELECT id_afectado FROM hito WHERE nombre_hito = p_nombre;
$$ LANGUAGE sql;
CREATE FUNCTION dato_afectado_via(p_tramo VARCHAR) RETURNS INTEGER AS $$
    SELECT id_afectado FROM via WHERE nombre_tramo = p_tramo;
$$ LANGUAGE sql;
CREATE FUNCTION dato_usuario(p_clave VARCHAR) RETURNS INTEGER AS $$
    SELECT id_usuario FROM visitante WHERE numero_documento = p_clave
    UNION ALL SELECT id_usuario FROM guia WHERE registro_turistico_nacional = p_clave
    UNION ALL SELECT id_usuario FROM institucion WHERE rif = p_clave;
$$ LANGUAGE sql;
CREATE FUNCTION dato_validador(p_clave VARCHAR) RETURNS INTEGER AS $$
    SELECT id_validador FROM guia WHERE registro_turistico_nacional = p_clave
    UNION ALL SELECT id_validador FROM comercio WHERE rif = p_clave;
$$ LANGUAGE sql;


-- ===== Territorio =====

CALL sp_crear_estado('Mérida', 'Libertador', ARRAY['El Sagrario', 'Milla', 'Domingo Peña']);
CALL sp_crear_municipio('Mérida', 'Santos Marquina', ARRAY['Tabay']);
CALL sp_crear_municipio('Mérida', 'Rangel', ARRAY['Mucuchíes']);
CALL sp_crear_estado('Distrito Capital', 'Libertador', ARRAY['Catedral', 'Altagracia', 'El Recreo']);
CALL sp_crear_estado('Falcón', 'Miranda', ARRAY['Santa Ana', 'San Gabriel']);
CALL sp_crear_municipio('Falcón', 'Colina', ARRAY['La Vela de Coro']);


-- ===== Vias =====

CALL sp_crear_via('Avenida 4 Bolívar', 'avenida', 'asfalto en buen estado', 'habilitada', 1598, 1610, ARRAY['a pie', 'transporte público', 'vehículo adaptado']);
CALL sp_crear_via('Calle 24 Rangel', 'calle', 'asfalto con aceras amplias', 'habilitada', 1570, 1600, ARRAY['a pie', 'bicicleta']);
CALL sp_crear_via('Avenida Don Tulio Febres Cordero', 'avenida', 'asfalto con huecos en el canal derecho', 'cierre parcial', 1590, 1640, ARRAY['a pie', 'transporte público']);
CALL sp_crear_via('Carretera Trasandina, tramo Tabay', 'avenida', 'asfalto de montaña con curvas', 'habilitada', 1700, 1780, ARRAY['transporte público', 'vehículo adaptado', 'bicicleta']);
CALL sp_crear_via('Sendero Laguna de Mucubají', 'sendero', 'tierra y piedra, terreno de páramo', 'habilitada', 3540, 3600, ARRAY['a pie']);
CALL sp_crear_via('Bulevar Plaza Bolívar de Caracas', 'bulevar', 'adoquines peatonales', 'habilitada', 900, 905, ARRAY['a pie', 'vehículo adaptado']);
CALL sp_crear_via('Calle San Jacinto a Traposos', 'bulevar', 'adoquines peatonales', 'habilitada', 898, 902, ARRAY['a pie']);
CALL sp_crear_via('Avenida Norte', 'avenida', 'asfalto', 'habilitada', 905, 930, ARRAY['a pie', 'transporte público']);
CALL sp_crear_via('Avenida México', 'avenida', 'asfalto, obras del colector', 'cierre total', 880, 890, ARRAY['transporte público']);
CALL sp_crear_via('Calle Este 2 Los Caobos', 'calle', 'asfalto', 'cierre total', 885, 888, ARRAY['a pie']);
CALL sp_crear_via('Paseo Talavera', 'bulevar', 'calle colonial empedrada', 'habilitada', 18, 22, ARRAY['a pie', 'bicicleta']);
CALL sp_crear_via('Avenida Los Médanos', 'avenida', 'asfalto con arena acumulada', 'habilitada', 10, 25, ARRAY['bicicleta', 'transporte público', 'vehículo adaptado']);
CALL sp_crear_via('Calle Bolívar de La Vela', 'calle', 'asfalto', 'habilitada', 2, 6, ARRAY['a pie', 'bicicleta']);


-- ===== Categorias e hitos =====
-- Van en una sola transaccion: las primeras categorias necesitan un hito (T4) y cada hito una categoria (T3).

BEGIN;
CALL sp_crear_categoria('Histórico', NULL);
CALL sp_crear_categoria('Religioso', NULL);
CALL sp_crear_categoria('Natural', NULL);
CALL sp_crear_categoria('Cultural', NULL);
CALL sp_crear_categoria('Arquitectónico', NULL);
CALL sp_crear_categoria('Recreativo', NULL);

-- Merida
CALL sp_crear_hito('Mérida', 'Libertador', 'El Sagrario', 'Plaza Bolívar de Mérida', 'disponible', true, 'buena',
    8.598000, -71.145000, 1600, NULL, dato_via('Avenida 4 Bolívar'),
    ARRAY[dato_categoria('Histórico'), dato_categoria('Recreativo')], NULL, NULL, NULL);
CALL sp_crear_hito('Mérida', 'Libertador', 'El Sagrario', 'Catedral Basílica de Mérida', 'disponible', false, 'muy buena',
    8.597800, -71.144200, 1605, 42, dato_via('Avenida 4 Bolívar'),
    ARRAY[dato_categoria('Religioso'), dato_categoria('Arquitectónico')],
    ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('07:00'::time, ARRAY[7]), array_fill('19:00'::time, ARRAY[7]));
CALL sp_crear_hito('Mérida', 'Libertador', 'El Sagrario', 'Teleférico Mukumbarí', 'disponible', false, 'muy buena',
    8.592500, -71.143000, 1577, 25, dato_via('Calle 24 Rangel'),
    ARRAY[dato_categoria('Natural'), dato_categoria('Recreativo')],
    ARRAY['miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('08:00'::time, ARRAY[5]), array_fill('15:00'::time, ARRAY[5]));
CALL sp_crear_hito('Mérida', 'Libertador', 'El Sagrario', 'Parque Las Heroínas', 'disponible', true, 'regular',
    8.593000, -71.144000, 1580, NULL, dato_via('Calle 24 Rangel'),
    ARRAY[dato_categoria('Recreativo'), dato_categoria('Histórico')], NULL, NULL, NULL);
CALL sp_crear_hito('Mérida', 'Libertador', 'Milla', 'Plaza Milla', 'disponible', true, 'buena',
    8.602000, -71.147000, 1630, NULL, dato_via('Avenida Don Tulio Febres Cordero'),
    ARRAY[dato_categoria('Recreativo')], NULL, NULL, NULL);
CALL sp_crear_hito('Mérida', 'Libertador', 'Domingo Peña', 'Parque Metropolitano Albarregas', 'en restauración', true, 'regular',
    8.585000, -71.160000, 1550, NULL, dato_via('Avenida Don Tulio Febres Cordero'),
    ARRAY[dato_categoria('Natural')], NULL, NULL, NULL);
CALL sp_crear_hito('Mérida', 'Santos Marquina', 'Tabay', 'Aguas Termales La Musuy', 'disponible', false, 'buena',
    8.633000, -71.068000, 1720, NULL, dato_via('Carretera Trasandina, tramo Tabay'),
    ARRAY[dato_categoria('Natural')],
    ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('08:00'::time, ARRAY[7]), array_fill('17:00'::time, ARRAY[7]));
CALL sp_crear_hito('Mérida', 'Rangel', 'Mucuchíes', 'Laguna de Mucubají', 'disponible', true, 'muy buena',
    8.797000, -70.827000, 3540, NULL, dato_via('Sendero Laguna de Mucubají'),
    ARRAY[dato_categoria('Natural')], NULL, NULL, NULL);
CALL sp_crear_hito('Mérida', 'Rangel', 'Mucuchíes', 'Capilla de Piedra de San Rafael', 'disponible', false, 'muy buena',
    8.722000, -70.923000, 3140, 12, dato_via('Sendero Laguna de Mucubají'),
    ARRAY[dato_categoria('Religioso'), dato_categoria('Arquitectónico')],
    ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('08:00'::time, ARRAY[7]), array_fill('17:00'::time, ARRAY[7]));

-- Distrito Capital
CALL sp_crear_hito('Distrito Capital', 'Libertador', 'Catedral', 'Plaza Bolívar de Caracas', 'disponible', true, 'buena',
    10.506100, -66.914600, 900, NULL, dato_via('Bulevar Plaza Bolívar de Caracas'),
    ARRAY[dato_categoria('Histórico'), dato_categoria('Recreativo')], NULL, NULL, NULL);
CALL sp_crear_hito('Distrito Capital', 'Libertador', 'Catedral', 'Catedral de Caracas', 'en restauración', false, 'regular',
    10.506400, -66.914100, 902, 35, dato_via('Bulevar Plaza Bolívar de Caracas'),
    ARRAY[dato_categoria('Religioso'), dato_categoria('Histórico')],
    ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('08:00'::time, ARRAY[7]), ARRAY['17:00', '17:00', '17:00', '17:00', '17:00', '17:00', '13:00']::time[]);
CALL sp_crear_hito('Distrito Capital', 'Libertador', 'Catedral', 'Casa Natal del Libertador', 'disponible', false, 'muy buena',
    10.504800, -66.913600, 898, 9, dato_via('Calle San Jacinto a Traposos'),
    ARRAY[dato_categoria('Histórico'), dato_categoria('Cultural')],
    ARRAY['martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('09:00'::time, ARRAY[6]), array_fill('16:00'::time, ARRAY[6]));
CALL sp_crear_hito('Distrito Capital', 'Libertador', 'Altagracia', 'Panteón Nacional', 'disponible', false, 'muy buena',
    10.513300, -66.912200, 925, 30, dato_via('Avenida Norte'),
    ARRAY[dato_categoria('Histórico'), dato_categoria('Arquitectónico')],
    ARRAY['martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('09:00'::time, ARRAY[6]), array_fill('16:00'::time, ARRAY[6]));
CALL sp_crear_hito('Distrito Capital', 'Libertador', 'El Recreo', 'Museo de Bellas Artes', 'disponible', false, 'buena',
    10.499700, -66.893200, 885, 20, dato_via('Avenida México'),
    ARRAY[dato_categoria('Cultural'), dato_categoria('Arquitectónico')],
    ARRAY['martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('09:00'::time, ARRAY[6]), array_fill('16:00'::time, ARRAY[6]));
CALL sp_crear_hito('Distrito Capital', 'Libertador', 'El Recreo', 'Parque Los Caobos', 'disponible', true, 'regular',
    10.500500, -66.895000, 886, NULL, dato_via('Avenida México'),
    ARRAY[dato_categoria('Natural'), dato_categoria('Recreativo')], NULL, NULL, NULL);

-- Falcon
CALL sp_crear_hito('Falcón', 'Miranda', 'Santa Ana', 'Plaza Bolívar de Coro', 'disponible', true, 'buena',
    11.407500, -69.676500, 20, NULL, dato_via('Paseo Talavera'),
    ARRAY[dato_categoria('Histórico'), dato_categoria('Recreativo')], NULL, NULL, NULL);
CALL sp_crear_hito('Falcón', 'Miranda', 'Santa Ana', 'Catedral de Coro', 'disponible', false, 'buena',
    11.407800, -69.675900, 21, 18, dato_via('Paseo Talavera'),
    ARRAY[dato_categoria('Religioso'), dato_categoria('Histórico')],
    ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('08:00'::time, ARRAY[7]), array_fill('18:00'::time, ARRAY[7]));
CALL sp_crear_hito('Falcón', 'Miranda', 'Santa Ana', 'Casa de las Ventanas de Hierro', 'disponible', false, 'muy buena',
    11.408300, -69.674800, 20, 8, dato_via('Paseo Talavera'),
    ARRAY[dato_categoria('Arquitectónico'), dato_categoria('Cultural')],
    ARRAY['martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    array_fill('09:00'::time, ARRAY[6]), array_fill('16:00'::time, ARRAY[6]));
CALL sp_crear_hito('Falcón', 'Miranda', 'San Gabriel', 'Parque Nacional Médanos de Coro', 'disponible', true, 'buena',
    11.450000, -69.660000, 15, NULL, dato_via('Avenida Los Médanos'),
    ARRAY[dato_categoria('Natural')], NULL, NULL, NULL);
CALL sp_crear_hito('Falcón', 'Miranda', 'San Gabriel', 'Monumento a la Federación', 'disponible', true, 'regular',
    11.429000, -69.661000, 18, 22, dato_via('Avenida Los Médanos'),
    ARRAY[dato_categoria('Histórico')], NULL, NULL, NULL);
CALL sp_crear_hito('Falcón', 'Colina', 'La Vela de Coro', 'Casa de la Aduana de La Vela', 'clausurado temporalmente', false, 'mala',
    11.459000, -69.567000, 4, 7, dato_via('Calle Bolívar de La Vela'),
    ARRAY[dato_categoria('Histórico'), dato_categoria('Arquitectónico')],
    ARRAY['martes', 'miércoles', 'jueves', 'viernes', 'sábado'],
    array_fill('09:00'::time, ARRAY[5]), array_fill('15:00'::time, ARRAY[5]));
COMMIT;

-- una categoria creada despues, ya asignada a un hito
CALL sp_crear_categoria('Paisajístico', dato_hito('Laguna de Mucubají'));


-- ===== Eventos temporales y puntos de anclaje =====

CALL sp_crear_evento('Feria Internacional del Sol', '2027-02-10', '2027-02-16', dato_hito('Plaza Bolívar de Mérida'));
CALL sp_crear_evento('Misa de Gallo', '2026-12-24', '2026-12-24', dato_hito('Catedral Basílica de Mérida'));
CALL sp_crear_evento('Festival de Teatro de Caracas', '2027-03-20', '2027-04-05', dato_hito('Plaza Bolívar de Caracas'));
CALL sp_crear_evento('Fiestas patronales de Coro', '2026-07-24', '2026-07-26', dato_hito('Catedral de Coro'));
CALL sp_crear_evento('Ruta nocturna de los Médanos', '2026-12-05', '2026-12-06', dato_hito('Parque Nacional Médanos de Coro'));

CALL sp_crear_punto_anclaje(8.598050, -71.145020, 1.50, 90, 0, 0, 'rv3d-estatua-bolivar-merida', 30, 1.0, dato_hito('Plaza Bolívar de Mérida'));
CALL sp_crear_punto_anclaje(8.597750, -71.144180, 2.00, 270, 5, 0, 'rv3d-fachada-catedral-merida', 25, 1.2, dato_hito('Catedral Basílica de Mérida'));
CALL sp_crear_punto_anclaje(10.513250, -66.912150, 1.20, 180, 0, 0, 'rv3d-panteon-nacional', 40, 1.5, dato_hito('Panteón Nacional'));
CALL sp_crear_punto_anclaje(11.450100, -69.660200, 0.50, 45, -10, 0, 'rv3d-duna-medanos', 60, 2.0, dato_hito('Parque Nacional Médanos de Coro'));
CALL sp_crear_punto_anclaje(11.407850, -69.675950, 1.80, 0, 0, 0, 'rv3d-campanario-coro', 20, 1.0, dato_hito('Catedral de Coro'));


-- ===== Paradas =====

CALL sp_crear_parada('MET-L1-CAP', 'Metro Capitolio', 'metro', 0.50, 'accesible con ascensor', 10.505000, -66.915500, 898,
    '05:30', '23:00', 'activa', 4, 1200, true, true, true, true, false, false,
    ARRAY[dato_via('Bulevar Plaza Bolívar de Caracas'), dato_via('Calle San Jacinto a Traposos')]);
CALL sp_crear_parada('MET-L1-BA', 'Metro Bellas Artes', 'metro', 0.50, 'accesible con rampa', 10.499000, -66.894000, 884,
    '05:30', '23:00', 'fuera de servicio', 4, 1000, true, true, true, true, false, false,
    ARRAY[dato_via('Avenida México'), dato_via('Calle Este 2 Los Caobos')]);
CALL sp_crear_parada('MET-L1-LH', 'Metro La Hoyada', 'metro', 0.50, 'accesible con ascensor', 10.502000, -66.911000, 905,
    '05:30', '23:00', 'activa', 4, 1100, true, true, true, true, false, false,
    ARRAY[dato_via('Avenida Norte')]);
CALL sp_crear_parada('TEL-MUK-BAR', 'Estación Barinitas del Teleférico', 'transporte por cable', 20.00, 'accesible con ascensor', 8.592300, -71.142800, 1577,
    '08:00', '15:00', 'activa', 15, 300, true, true, true, true, false, false,
    ARRAY[dato_via('Calle 24 Rangel')]);
CALL sp_crear_parada('TRO-MER-CEN', 'Trolmérida Estación Centro', 'autobús', 0.30, 'accesible', 8.601000, -71.148000, 1625,
    '06:00', '20:00', 'en mantenimiento', 10, 200, true, true, true, false, false, true,
    ARRAY[dato_via('Avenida Don Tulio Febres Cordero')]);
CALL sp_crear_parada('BUS-MER-TAB', 'Parada de Tabay', 'autobús', 0.40, 'sin rampa', 8.632000, -71.069000, 1715,
    '06:00', '19:00', 'activa', 20, 40, true, false, false, false, false, false,
    ARRAY[dato_via('Carretera Trasandina, tramo Tabay')]);
CALL sp_crear_parada('BUS-CORO-CEN', 'Terminal de Coro', 'autobús', 0.40, 'accesible', 11.406000, -69.677000, 19,
    '05:00', '21:00', 'activa', 15, 500, true, true, true, true, true, false,
    ARRAY[dato_via('Paseo Talavera')]);
CALL sp_crear_parada('BUS-CORO-MED', 'Parada Los Médanos', 'autobús', 0.40, 'sin rampa', 11.448000, -69.661000, 14,
    '06:00', '18:00', 'activa', 25, 30, true, false, false, false, false, true,
    ARRAY[dato_via('Avenida Los Médanos')]);
CALL sp_crear_parada('EMB-LV-01', 'Embarcadero de La Vela', 'embarcadero costero', 2.00, 'accesible con rampa', 11.460000, -69.566000, 2,
    '07:00', '17:00', 'activa', 60, 80, true, false, true, true, false, false,
    ARRAY[dato_via('Calle Bolívar de La Vela')]);

CALL sp_agregar_hito_cercano('MET-L1-CAP', dato_hito('Plaza Bolívar de Caracas'));
CALL sp_agregar_hito_cercano('MET-L1-CAP', dato_hito('Catedral de Caracas'));
CALL sp_agregar_hito_cercano('MET-L1-BA', dato_hito('Museo de Bellas Artes'));
CALL sp_agregar_hito_cercano('MET-L1-LH', dato_hito('Panteón Nacional'));
CALL sp_agregar_hito_cercano('TEL-MUK-BAR', dato_hito('Parque Las Heroínas'));
CALL sp_agregar_hito_cercano('BUS-CORO-CEN', dato_hito('Plaza Bolívar de Coro'));
CALL sp_agregar_hito_cercano('BUS-CORO-MED', dato_hito('Parque Nacional Médanos de Coro'));
CALL sp_agregar_hito_cercano('EMB-LV-01', dato_hito('Casa de la Aduana de La Vela'));


-- ===== Usuarios =====

CALL sp_registrar_visitante('cédula', '18456789', 'María Fernanda', 'Rodríguez Pérez', 'Venezuela', 'español', '+58 414 7123456', 'O+', NULL, 'clave123');
CALL sp_registrar_visitante('cédula', '20123456', 'José Gregorio', 'Hernández Silva', 'Venezuela', 'español', '+58 412 5550101', 'A+', ARRAY['silla de ruedas'], 'clave123');
CALL sp_registrar_visitante('pasaporte', 'AB1234567', 'Lucía', 'Martínez Ospina', 'Colombia', 'español', '+57 310 4567890', 'B+', NULL, 'clave123');
CALL sp_registrar_visitante('pasaporte', 'X98765432', 'John', 'Smith', 'Estados Unidos', 'inglés', '+1 305 5550199', 'A-', NULL, 'clave123');
CALL sp_registrar_visitante('cédula', '25987654', 'Andrea Carolina', 'Gómez Rivas', 'Venezuela', 'español', '+58 424 3216549', 'AB+', ARRAY['baja visión'], 'clave123');
CALL sp_registrar_visitante('pasaporte', 'C55511122', 'Giulia', 'Rossi', 'Italia', 'italiano', '+39 333 1234567', 'O-', NULL, 'clave123');
CALL sp_registrar_visitante('cédula', '15678901', 'Carlos Eduardo', 'Mendoza Lara', 'Venezuela', 'español', '+58 416 6547890', 'O+', NULL, 'clave123');
CALL sp_registrar_visitante('cédula', '27345678', 'Valentina', 'Torres Uzcátegui', 'Venezuela', 'español', '+58 414 9876543', 'A+', NULL, 'clave123');
CALL sp_registrar_visitante('pasaporte', 'DE7654321', 'Hans', 'Müller', 'Alemania', 'alemán', '+49 151 2345678', 'B-', ARRAY['movilidad reducida', 'perro de asistencia'], 'clave123');
CALL sp_registrar_visitante('cédula', '12345678', 'Rosa Elena', 'Briceño Paredes', 'Venezuela', 'español', '+58 274 2445566', 'O+', ARRAY['movilidad reducida'], 'clave123');

CALL sp_registrar_guia('RTN-MER-0001', 'LIC-2019-045', 'Guía de turismo certificado por INATUR', 7, 15.00, 'Mérida', ARRAY['español', 'inglés'], ARRAY['montaña', 'historia local'], 'clave123');
CALL sp_registrar_guia('RTN-DC-0002', 'LIC-2017-112', 'Guía de turismo certificado por INATUR', 9, 18.00, 'Distrito Capital', ARRAY['español', 'inglés', 'francés'], ARRAY['historia', 'arte'], 'clave123');
CALL sp_registrar_guia('RTN-FAL-0003', 'LIC-2020-078', 'Guía local avalado por la Alcaldía de Miranda', 5, 12.00, 'Falcón', ARRAY['español'], ARRAY['arquitectura colonial', 'naturaleza'], 'clave123');
CALL sp_registrar_guia('RTN-MER-0004', 'LIC-2021-019', 'Guía de alta montaña certificado', 4, 20.00, 'Mérida', ARRAY['español', 'alemán'], ARRAY['alta montaña', 'observación de aves'], 'clave123');

CALL sp_registrar_comercio('J-30123456-7', 'Heladería Coromoto C.A.', 'heladería', 40, 'PS-MER-2024-0311', '10:00', '21:00', '01020123450001234567', 8.593500, -71.143200, 1580, 'clave123');
CALL sp_registrar_comercio('J-40234567-8', 'Posada Casa Sol C.A.', 'hospedaje', 30, 'PS-MER-2023-0987', '07:00', '22:00', '01340456780002345678', 8.599000, -71.145500, 1605, 'clave123');
CALL sp_registrar_comercio('J-31345678-9', 'Café El Gato Negro C.A.', 'cafetería', 25, 'PS-DC-2024-1520', '07:00', '19:00', '01050789010003456789', 10.505800, -66.915000, 905, 'clave123');
CALL sp_registrar_comercio('J-29456789-0', 'Bicitours Coro C.A.', 'alquiler de bicicletas', 15, 'PS-FAL-2025-0042', '08:00', '18:00', '01910012340004567890', 11.408500, -69.675000, 20, 'clave123');
CALL sp_registrar_comercio('J-41567890-1', 'Restaurante El Tinajero C.A.', 'restaurante', 60, 'PS-FAL-2024-0199', '11:00', '22:00', '01020567890005678901', 11.407000, -69.676500, 22, 'clave123');

CALL sp_registrar_institucion('G-20000001-0', 'Instituto del Patrimonio Cultural', 'nacional', 'Ana Teresa Lozada', 'Decreto de creación N° 1.200', 'clave123');
CALL sp_registrar_institucion('G-20000102-3', 'Corporación Merideña de Turismo', 'estadal', 'Luis Alberto Contreras', 'Decreto estadal N° 045', 'clave123');
CALL sp_registrar_institucion('G-20000203-6', 'Alcaldía del Municipio Miranda', 'municipal', 'Carmen Yolanda Medina', 'Ordenanza municipal N° 12', 'clave123');

CALL sp_registrar_administrador('admin', 'Giovanni Libertella', 'admin123');
CALL sp_registrar_administrador('soporte', 'Equipo de soporte RutasVenezuela', 'clave123');


-- ===== Rutas =====

CALL sp_crear_ruta_fija('Mérida', 'Libertador', 'Centro histórico de Mérida', 150, '08:00', 'bajo',
    ARRAY[dato_categoria('Histórico'), dato_categoria('Religioso')],
    ARRAY[dato_punto_hito('Plaza Bolívar de Mérida'), dato_punto_hito('Catedral Basílica de Mérida'),
          dato_punto_hito('Parque Las Heroínas'), dato_punto_parada('TEL-MUK-BAR'), dato_punto_hito('Teleférico Mukumbarí')],
    ARRAY[0, 5, 15, 3, 2], ARRAY[0, 0.10, 0.80, 0.10, 0.05]);
CALL sp_crear_ruta_fija('Mérida', 'Rangel', 'Páramo de Mucuchíes', 240, '07:00', 'alto',
    ARRAY[dato_categoria('Natural'), dato_categoria('Religioso')],
    ARRAY[dato_punto_hito('Capilla de Piedra de San Rafael'), dato_punto_hito('Laguna de Mucubají')],
    ARRAY[0, 35], ARRAY[0, 14.50]);
CALL sp_crear_ruta_fija('Mérida', 'Santos Marquina', 'Termales de Tabay', 180, '09:00', 'medio',
    ARRAY[dato_categoria('Natural')],
    ARRAY[dato_punto_parada('BUS-MER-TAB'), dato_punto_hito('Aguas Termales La Musuy')],
    ARRAY[0, 20], ARRAY[0, 1.80]);
CALL sp_crear_ruta_fija('Distrito Capital', 'Libertador', 'Caracas bolivariana', 180, '09:00', 'bajo',
    ARRAY[dato_categoria('Histórico')],
    ARRAY[dato_punto_hito('Plaza Bolívar de Caracas'), dato_punto_hito('Catedral de Caracas'),
          dato_punto_hito('Casa Natal del Libertador'), dato_punto_parada('MET-L1-LH'), dato_punto_hito('Panteón Nacional')],
    ARRAY[0, 2, 5, 10, 12], ARRAY[0, 0.05, 0.30, 0.60, 1.10]);
CALL sp_crear_ruta_fija('Distrito Capital', 'Libertador', 'Caracas de museos', 120, '10:00', 'bajo',
    ARRAY[dato_categoria('Cultural'), dato_categoria('Recreativo')],
    ARRAY[dato_punto_parada('MET-L1-BA'), dato_punto_hito('Museo de Bellas Artes'), dato_punto_hito('Parque Los Caobos')],
    ARRAY[0, 5, 8], ARRAY[0, 0.30, 0.40]);
CALL sp_crear_ruta_fija('Falcón', 'Miranda', 'Coro colonial', 120, '08:30', 'bajo',
    ARRAY[dato_categoria('Histórico'), dato_categoria('Arquitectónico')],
    ARRAY[dato_punto_hito('Plaza Bolívar de Coro'), dato_punto_hito('Catedral de Coro'),
          dato_punto_hito('Casa de las Ventanas de Hierro'), dato_punto_parada('BUS-CORO-CEN')],
    ARRAY[0, 2, 4, 8], ARRAY[0, 0.05, 0.15, 0.40]);
CALL sp_crear_ruta_fija('Falcón', 'Miranda', 'Médanos y Federación', 150, '07:30', 'medio',
    ARRAY[dato_categoria('Natural'), dato_categoria('Histórico')],
    ARRAY[dato_punto_hito('Monumento a la Federación'), dato_punto_parada('BUS-CORO-MED'), dato_punto_hito('Parque Nacional Médanos de Coro')],
    ARRAY[0, 15, 10], ARRAY[0, 2.20, 0.30]);

CALL sp_crear_ruta_dinamica('cédula', '18456789', 'Mérida', 'Libertador', 'Mi paseo por Mérida', 90, '16:00', 'bajo',
    ARRAY['a pie'], ARRAY[dato_categoria('Recreativo')],
    ARRAY[dato_punto_hito('Plaza Milla'), dato_punto_hito('Plaza Bolívar de Mérida')],
    ARRAY[0, 20], ARRAY[0, 1.20]);
CALL sp_crear_ruta_dinamica('pasaporte', 'X98765432', 'Distrito Capital', 'Libertador', 'Domingo en Caracas', 120, '10:00', 'bajo',
    ARRAY['a pie', 'transporte público'], ARRAY[dato_categoria('Histórico')],
    ARRAY[dato_punto_hito('Plaza Bolívar de Caracas'), dato_punto_parada('MET-L1-CAP'), dato_punto_hito('Panteón Nacional')],
    ARRAY[0, 3, 15], ARRAY[0, 0.15, 1.00]);
CALL sp_crear_ruta_dinamica('pasaporte', 'C55511122', 'Falcón', 'Miranda', 'Coro en bicicleta', 100, '07:00', 'medio',
    ARRAY['bicicleta'], ARRAY[dato_categoria('Histórico'), dato_categoria('Natural')],
    ARRAY[dato_punto_hito('Plaza Bolívar de Coro'), dato_punto_hito('Monumento a la Federación')],
    ARRAY[0, 18], ARRAY[0, 3.10]);

CALL sp_adscribir_guia(dato_ruta('Centro histórico de Mérida'), 'RTN-MER-0001', 'LIC-2019-045');
CALL sp_adscribir_guia(dato_ruta('Páramo de Mucuchíes'), 'RTN-MER-0004', 'LIC-2021-019');
CALL sp_adscribir_guia(dato_ruta('Termales de Tabay'), 'RTN-MER-0004', 'LIC-2021-019');
CALL sp_adscribir_guia(dato_ruta('Caracas bolivariana'), 'RTN-DC-0002', 'LIC-2017-112');
CALL sp_adscribir_guia(dato_ruta('Caracas de museos'), 'RTN-DC-0002', 'LIC-2017-112');
CALL sp_adscribir_guia(dato_ruta('Coro colonial'), 'RTN-FAL-0003', 'LIC-2020-078');
CALL sp_adscribir_guia(dato_ruta('Médanos y Federación'), 'RTN-FAL-0003', 'LIC-2020-078');


-- ===== Servicios y experiencias =====

CALL sp_crear_servicio('Helado de cuatro sabores', 'gastronomía', 'J-30123456-7');
CALL sp_crear_servicio('Tour de helados exóticos', 'gastronomía', 'J-30123456-7');
CALL sp_crear_servicio('Noche en habitación doble', 'hospedaje', 'J-40234567-8');
CALL sp_crear_servicio('Desayuno andino', 'gastronomía', 'J-40234567-8');
CALL sp_crear_servicio('Café y pastelería caraqueña', 'gastronomía', 'J-31345678-9');
CALL sp_crear_servicio('Alquiler de bicicleta por día', 'alquiler de bicicletas', 'J-29456789-0');
CALL sp_crear_servicio('Tour guiado en bicicleta', 'alquiler de bicicletas', 'J-29456789-0');
CALL sp_crear_servicio('Almuerzo falconiano', 'gastronomía', 'J-41567890-1');

CALL sp_crear_experiencia('Mérida dulce y colonial', '2026-11-01', 'Recorrido por el centro histórico con parada en la heladería de los récords.',
    35.00, 20, 10.00, '2027-03-31', 'MERIDA10', 'J-30123456-7', 'RTN-MER-0001', 'LIC-2019-045',
    dato_ruta('Centro histórico de Mérida'),
    ARRAY[dato_hito('Catedral Basílica de Mérida'), dato_hito('Plaza Bolívar de Mérida')], ARRAY['Tour de helados exóticos']);
CALL sp_crear_experiencia('Noche andina en el páramo', '2026-10-15', 'Excursión a la Laguna de Mucubají con noche en posada y desayuno andino.',
    60.00, 10, 5.00, '2027-02-28', NULL, 'J-40234567-8', 'RTN-MER-0004', 'LIC-2021-019',
    dato_ruta('Páramo de Mucuchíes'),
    ARRAY[dato_hito('Laguna de Mucubají')], ARRAY['Noche en habitación doble', 'Desayuno andino']);
CALL sp_crear_experiencia('Caracas histórica con café', '2026-11-10', 'Visita guiada al Panteón y la Casa Natal, con café en la esquina de La Torre.',
    25.00, 15, 0, '2027-01-31', 'CCS2026', 'J-31345678-9', 'RTN-DC-0002', 'LIC-2017-112',
    dato_ruta('Caracas bolivariana'),
    ARRAY[dato_hito('Panteón Nacional'), dato_hito('Casa Natal del Libertador')], ARRAY['Café y pastelería caraqueña']);
CALL sp_crear_experiencia('Coro en dos ruedas', '2026-09-01', 'Paseo en bicicleta por la zona colonial de Coro.',
    30.00, 12, 15.00, '2026-11-15', NULL, 'J-29456789-0', 'RTN-FAL-0003', 'LIC-2020-078',
    dato_ruta('Coro colonial'),
    ARRAY[dato_hito('Catedral de Coro')], ARRAY['Tour guiado en bicicleta']);
CALL sp_crear_experiencia('Sabores de Falcón', '2026-11-20', 'Almuerzo típico falconiano después de recorrer los médanos.',
    20.00, 25, 0, '2027-04-30', NULL, 'J-41567890-1', 'RTN-FAL-0003', 'LIC-2020-078',
    dato_ruta('Médanos y Federación'), NULL, ARRAY['Almuerzo falconiano']);


-- ===== Niveles y colecciones (antes de las visitas, para que los triggers los den) =====

CALL sp_crear_nivel('Explorador', 1, 3, 5.00);
CALL sp_crear_nivel('Viajero', 2, 6, 10.00);
CALL sp_crear_nivel('Embajador', 4, 10, 15.00);

CALL sp_crear_coleccion('Plazas Bolívar de Venezuela', 'Visita las plazas Bolívar de Mérida, Caracas y Coro.', 'insignia-plazas-bolivar.png',
    'G-20000001-0', ARRAY[dato_hito('Plaza Bolívar de Mérida'), dato_hito('Plaza Bolívar de Caracas'), dato_hito('Plaza Bolívar de Coro')]);
CALL sp_crear_coleccion('Joyas coloniales de Coro', 'Patrimonio de la Humanidad: la catedral, la Casa de las Ventanas de Hierro y la plaza.', 'insignia-coro-colonial.png',
    'G-20000203-6', ARRAY[dato_hito('Catedral de Coro'), dato_hito('Casa de las Ventanas de Hierro'), dato_hito('Plaza Bolívar de Coro')]);
CALL sp_crear_coleccion('Andes merideños', 'El teleférico más alto del mundo y la laguna del páramo.', 'insignia-andes.png',
    'G-20000102-3', ARRAY[dato_hito('Teleférico Mukumbarí'), dato_hito('Laguna de Mucubají')]);


-- ===== Seguimiento de rutas (FVA-03) =====

CALL sp_seguir_ruta('cédula', '18456789', dato_ruta('Centro histórico de Mérida'));
CALL sp_seguir_ruta('cédula', '18456789', dato_ruta('Mi paseo por Mérida'));
CALL sp_seguir_ruta('cédula', '20123456', dato_ruta('Caracas de museos'));
CALL sp_seguir_ruta('cédula', '25987654', dato_ruta('Centro histórico de Mérida'));
CALL sp_seguir_ruta('cédula', '15678901', dato_ruta('Caracas bolivariana'));
CALL sp_seguir_ruta('cédula', '27345678', dato_ruta('Médanos y Federación'));
CALL sp_seguir_ruta('pasaporte', 'DE7654321', dato_ruta('Páramo de Mucuchíes'));


-- ===== Recorridos y visitas =====

-- Maria Fernanda: completa dos rutas y las tres plazas Bolivar (sube a Viajero y gana una insignia)
CALL sp_iniciar_recorrido('cédula', '18456789', dato_ruta('Centro histórico de Mérida'), '2026-10-10 08:15');
CALL sp_registrar_visita('cédula', '18456789', dato_hito('Plaza Bolívar de Mérida'), '2026-10-10 08:20');
CALL sp_registrar_visita('cédula', '18456789', dato_hito('Catedral Basílica de Mérida'), '2026-10-10 08:40');
CALL sp_registrar_visita('cédula', '18456789', dato_hito('Parque Las Heroínas'), '2026-10-10 09:10');
CALL sp_registrar_visita('cédula', '18456789', dato_hito('Teleférico Mukumbarí'), '2026-10-10 09:30');
CALL sp_terminar_recorrido('cédula', '18456789', '2026-10-10 08:15', true, '2026-10-10 11:00');
CALL sp_iniciar_recorrido('cédula', '18456789', dato_ruta('Mi paseo por Mérida'), '2026-10-18 16:00');
CALL sp_registrar_visita('cédula', '18456789', dato_hito('Plaza Milla'), '2026-10-18 16:05');
CALL sp_registrar_visita('cédula', '18456789', dato_hito('Plaza Bolívar de Mérida'), '2026-10-18 16:40');
CALL sp_terminar_recorrido('cédula', '18456789', '2026-10-18 16:00', true, '2026-10-18 17:20');
CALL sp_registrar_visita('cédula', '18456789', dato_hito('Plaza Bolívar de Caracas'), '2026-11-07 10:00');
CALL sp_registrar_visita('cédula', '18456789', dato_hito('Plaza Bolívar de Coro'), '2026-11-21 09:00');

-- Jose Gregorio: Caracas
CALL sp_iniciar_recorrido('cédula', '20123456', dato_ruta('Caracas bolivariana'), '2026-10-24 09:00');
CALL sp_registrar_visita('cédula', '20123456', dato_hito('Plaza Bolívar de Caracas'), '2026-10-24 09:05');
CALL sp_registrar_visita('cédula', '20123456', dato_hito('Catedral de Caracas'), '2026-10-24 09:20');
CALL sp_registrar_visita('cédula', '20123456', dato_hito('Casa Natal del Libertador'), '2026-10-24 10:00');
CALL sp_registrar_visita('cédula', '20123456', dato_hito('Panteón Nacional'), '2026-10-24 11:30');
CALL sp_terminar_recorrido('cédula', '20123456', '2026-10-24 09:00', true, '2026-10-24 12:15');
CALL sp_iniciar_recorrido('cédula', '20123456', dato_ruta('Caracas de museos'), '2026-11-14 10:00');
CALL sp_registrar_visita('cédula', '20123456', dato_hito('Museo de Bellas Artes'), '2026-11-14 10:30');
CALL sp_terminar_recorrido('cédula', '20123456', '2026-11-14 10:00', false, '2026-11-14 11:00');

-- Lucia: Coro colonial completa (gana la insignia de Coro)
CALL sp_iniciar_recorrido('pasaporte', 'AB1234567', dato_ruta('Coro colonial'), '2026-11-06 08:30');
CALL sp_registrar_visita('pasaporte', 'AB1234567', dato_hito('Plaza Bolívar de Coro'), '2026-11-06 08:35');
CALL sp_registrar_visita('pasaporte', 'AB1234567', dato_hito('Catedral de Coro'), '2026-11-06 09:00');
CALL sp_registrar_visita('pasaporte', 'AB1234567', dato_hito('Casa de las Ventanas de Hierro'), '2026-11-06 09:45');
CALL sp_terminar_recorrido('pasaporte', 'AB1234567', '2026-11-06 08:30', true, '2026-11-06 10:40');

-- John: su ruta dinamica en Caracas
CALL sp_iniciar_recorrido('pasaporte', 'X98765432', dato_ruta('Domingo en Caracas'), '2026-11-15 10:00');
CALL sp_registrar_visita('pasaporte', 'X98765432', dato_hito('Plaza Bolívar de Caracas'), '2026-11-15 10:10');
CALL sp_registrar_visita('pasaporte', 'X98765432', dato_hito('Panteón Nacional'), '2026-11-15 11:00');
CALL sp_terminar_recorrido('pasaporte', 'X98765432', '2026-11-15 10:00', true, '2026-11-15 12:00');
CALL sp_registrar_visita('pasaporte', 'X98765432', dato_hito('Parque Los Caobos'), '2026-11-12 17:30');

-- Andrea y Rosa: Merida
CALL sp_iniciar_recorrido('cédula', '25987654', dato_ruta('Centro histórico de Mérida'), '2026-11-21 08:00');
CALL sp_registrar_visita('cédula', '25987654', dato_hito('Plaza Bolívar de Mérida'), '2026-11-21 08:10');
CALL sp_registrar_visita('cédula', '25987654', dato_hito('Catedral Basílica de Mérida'), '2026-11-21 08:30');
CALL sp_terminar_recorrido('cédula', '25987654', '2026-11-21 08:00', false, '2026-11-21 09:30');
CALL sp_registrar_visita('cédula', '12345678', dato_hito('Catedral Basílica de Mérida'), '2026-11-08 07:30');
CALL sp_registrar_visita('cédula', '12345678', dato_hito('Plaza Bolívar de Mérida'), '2026-11-08 08:15');

-- Giulia y Valentina: Falcon
CALL sp_iniciar_recorrido('pasaporte', 'C55511122', dato_ruta('Coro en bicicleta'), '2026-11-19 07:00');
CALL sp_registrar_visita('pasaporte', 'C55511122', dato_hito('Plaza Bolívar de Coro'), '2026-11-19 07:05');
CALL sp_registrar_visita('pasaporte', 'C55511122', dato_hito('Monumento a la Federación'), '2026-11-19 07:40');
CALL sp_terminar_recorrido('pasaporte', 'C55511122', '2026-11-19 07:00', true, '2026-11-19 08:45');
CALL sp_iniciar_recorrido('cédula', '27345678', dato_ruta('Médanos y Federación'), '2026-11-22 07:30');
CALL sp_registrar_visita('cédula', '27345678', dato_hito('Monumento a la Federación'), '2026-11-22 07:35');
CALL sp_registrar_visita('cédula', '27345678', dato_hito('Parque Nacional Médanos de Coro'), '2026-11-22 08:30');
CALL sp_terminar_recorrido('cédula', '27345678', '2026-11-22 07:30', true, '2026-11-22 10:00');

-- Hans y Carlos: paramo y Caracas
CALL sp_iniciar_recorrido('pasaporte', 'DE7654321', dato_ruta('Páramo de Mucuchíes'), '2026-11-15 07:00');
CALL sp_registrar_visita('pasaporte', 'DE7654321', dato_hito('Capilla de Piedra de San Rafael'), '2026-11-15 08:00');
CALL sp_registrar_visita('pasaporte', 'DE7654321', dato_hito('Laguna de Mucubají'), '2026-11-15 09:30');
CALL sp_terminar_recorrido('pasaporte', 'DE7654321', '2026-11-15 07:00', true, '2026-11-15 12:00');
CALL sp_registrar_visita('cédula', '15678901', dato_hito('Panteón Nacional'), '2026-10-31 10:00');
CALL sp_registrar_visita('cédula', '15678901', dato_hito('Catedral de Caracas'), '2026-11-28 09:00');
CALL sp_iniciar_recorrido('cédula', '15678901', dato_ruta('Caracas bolivariana'), '2026-11-28 08:50');


-- ===== Credenciales =====
-- Se usa un bloque DO para guardar el codigo generado y canjearlo despues.

DO $$
DECLARE
    v_codigo VARCHAR;
BEGIN
    -- canjeadas en hitos (dentro del horario, R14)
    CALL sp_comprar_credencial('cédula', '18456789', '2026-10-10 08:30', 2, 10.00, dato_hito('Catedral Basílica de Mérida'), NULL, v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('RTN-MER-0001'), '2026-10-10 08:38');
    v_codigo := NULL;
    CALL sp_comprar_credencial('cédula', '18456789', '2026-10-10 09:15', 2, 40.00, dato_hito('Teleférico Mukumbarí'), NULL, v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('RTN-MER-0001'), '2026-10-10 09:25');
    v_codigo := NULL;
    CALL sp_comprar_credencial('cédula', '20123456', '2026-10-24 11:00', 1, 5.00, dato_hito('Panteón Nacional'), NULL, v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('RTN-DC-0002'), '2026-10-24 11:20');
    v_codigo := NULL;
    CALL sp_comprar_credencial('pasaporte', 'AB1234567', '2026-11-06 09:30', 1, 8.00, dato_hito('Casa de las Ventanas de Hierro'), NULL, v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('RTN-FAL-0003'), '2026-11-06 09:40');
    v_codigo := NULL;
    CALL sp_comprar_credencial('pasaporte', 'DE7654321', '2026-11-15 08:00', 1, 3.00, dato_hito('Capilla de Piedra de San Rafael'), NULL, v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('RTN-MER-0004'), '2026-11-15 08:05');

    -- canjeadas por los guias durante la vigencia de sus experiencias (REP-04)
    v_codigo := NULL;
    CALL sp_comprar_credencial('cédula', '25987654', '2026-11-21 08:30', 2, 10.00, dato_hito('Catedral Basílica de Mérida'), NULL, v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('RTN-MER-0001'), '2026-11-21 08:35');
    v_codigo := NULL;
    CALL sp_comprar_credencial('cédula', '15678901', '2026-11-28 09:00', 3, 5.00, dato_hito('Catedral de Caracas'), NULL, v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('RTN-DC-0002'), '2026-11-28 09:05');

    -- canjeadas en servicios (dentro del horario del comercio)
    v_codigo := NULL;
    CALL sp_comprar_credencial('cédula', '18456789', '2026-10-10 15:00', 2, 12.00, NULL, 'Tour de helados exóticos', v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('J-30123456-7'), '2026-10-10 15:10');
    v_codigo := NULL;
    CALL sp_comprar_credencial('pasaporte', 'DE7654321', '2026-11-14 20:00', 2, 45.00, NULL, 'Noche en habitación doble', v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('J-40234567-8'), '2026-11-14 20:15');
    v_codigo := NULL;
    CALL sp_comprar_credencial('cédula', '20123456', '2026-10-24 12:30', 1, 6.00, NULL, 'Café y pastelería caraqueña', v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('J-31345678-9'), '2026-10-24 12:40');
    v_codigo := NULL;
    CALL sp_comprar_credencial('pasaporte', 'C55511122', '2026-11-19 08:00', 1, 15.00, NULL, 'Alquiler de bicicleta por día', v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('J-29456789-0'), '2026-11-19 08:05');
    v_codigo := NULL;
    CALL sp_comprar_credencial('cédula', '27345678', '2026-11-22 12:30', 3, 30.00, NULL, 'Almuerzo falconiano', v_codigo);
    CALL sp_canjear_credencial(v_codigo, dato_validador('J-41567890-1'), '2026-11-22 12:45');

    -- canceladas
    v_codigo := NULL;
    CALL sp_comprar_credencial('cédula', '25987654', '2026-11-21 10:00', 1, 40.00, dato_hito('Teleférico Mukumbarí'), NULL, v_codigo);
    CALL sp_cancelar_credencial(v_codigo);
    v_codigo := NULL;
    CALL sp_comprar_credencial('pasaporte', 'X98765432', '2026-11-15 13:00', 2, 12.00, NULL, 'Café y pastelería caraqueña', v_codigo);
    CALL sp_cancelar_credencial(v_codigo);
END;
$$;

-- emitidas para fechas futuras
CALL sp_comprar_credencial('cédula', '18456789', '2027-02-12 10:00', 4, 10.00, dato_hito('Plaza Bolívar de Mérida'), NULL);
CALL sp_comprar_credencial('cédula', '15678901', '2026-12-12 10:00', 2, 5.00, dato_hito('Casa Natal del Libertador'), NULL);
CALL sp_comprar_credencial('pasaporte', 'C55511122', '2026-12-19 12:00', 2, 20.00, NULL, 'Almuerzo falconiano');
CALL sp_comprar_credencial('cédula', '12345678', '2026-12-24 23:00', 3, 0, dato_hito('Catedral Basílica de Mérida'), NULL);

-- emitidas para dias que ya pasaron: quedan vencidas
CALL sp_comprar_credencial('cédula', '27345678', '2026-11-02 09:00', 1, 8.00, dato_hito('Catedral de Coro'), NULL);
CALL sp_comprar_credencial('pasaporte', 'AB1234567', '2026-11-07 10:00', 2, 30.00, NULL, 'Tour guiado en bicicleta');
CALL sp_vencer_credenciales();


-- ===== Evaluaciones (la marca de verificacion la calcula el trigger) =====

CALL sp_evaluar('cédula', '18456789', dato_evaluable_ruta('Centro histórico de Mérida'), 5, 5, 'Excelente ruta, el teleférico es imperdible.', '2026-10-11');
CALL sp_evaluar('cédula', '18456789', dato_hito('Catedral Basílica de Mérida'), 5, 4, 'Hermosa catedral, muy bien conservada.', '2026-10-11');
CALL sp_evaluar('cédula', '18456789', dato_evaluable_ruta('Mi paseo por Mérida'), 4, 4, 'Paseo tranquilo por la tarde.', '2026-10-19');
CALL sp_evaluar('cédula', '20123456', dato_evaluable_ruta('Caracas bolivariana'), 4, 3, 'Mucha historia; hay que cuidarse en algunas esquinas.', '2026-10-25');
CALL sp_evaluar('cédula', '20123456', dato_hito('Panteón Nacional'), 5, 4, 'Impresionante, el personal muy atento.', '2026-10-25');
CALL sp_evaluar('cédula', '20123456', dato_evaluable_ruta('Caracas de museos'), 3, 2, 'No pude terminarla: la avenida México estaba cerrada.', '2026-11-14');
CALL sp_evaluar('pasaporte', 'AB1234567', dato_evaluable_ruta('Coro colonial'), 5, 5, 'Coro es una joya, la ruta está muy bien armada.', '2026-11-07');
CALL sp_evaluar('pasaporte', 'AB1234567', dato_hito('Casa de las Ventanas de Hierro'), 5, 5, 'La casa es preciosa.', '2026-11-07');
CALL sp_evaluar('pasaporte', 'X98765432', dato_hito('Plaza Bolívar de Caracas'), 4, 3, 'Nice square, a lot of people on Sundays.', '2026-11-16');
CALL sp_evaluar('pasaporte', 'X98765432', dato_evaluable_ruta('Centro histórico de Mérida'), 4, 4, 'Me la recomendaron, todavía no la hago.', '2026-11-16');
CALL sp_evaluar('cédula', '25987654', dato_evaluable_ruta('Centro histórico de Mérida'), 3, 4, 'Me faltó subir al teleférico.', '2026-11-22');
CALL sp_evaluar('pasaporte', 'C55511122', dato_evaluable_ruta('Coro en bicicleta'), 5, 4, 'Bellissimo in bicicletta.', '2026-11-20');
CALL sp_evaluar('cédula', '27345678', dato_evaluable_ruta('Médanos y Federación'), 4, 4, 'Los médanos al amanecer son espectaculares.', '2026-11-23');
CALL sp_evaluar('pasaporte', 'DE7654321', dato_evaluable_ruta('Páramo de Mucuchíes'), 5, 5, 'Wunderschön, muy frío pero vale la pena.', '2026-11-16');
CALL sp_evaluar('pasaporte', 'DE7654321', dato_hito('Laguna de Mucubají'), 5, 5, 'La laguna es increíble.', '2026-11-16');
CALL sp_evaluar('cédula', '12345678', dato_hito('Catedral Basílica de Mérida'), 4, 5, 'Fui a misa temprano, muy bonita.', '2026-11-08');
CALL sp_evaluar('cédula', '15678901', dato_hito('Panteón Nacional'), 4, 4, 'Buena visita guiada.', '2026-11-01');


-- ===== Incidencias (R10 y R17 ponen el estado; FVA-03 manda las notificaciones) =====

DO $$
DECLARE
    v_numero INTEGER;
BEGIN
    -- 1. visitante, la valida y la cierra Cormetur
    CALL sp_reportar_incidencia(dato_usuario('20123456'), dato_afectado_via('Avenida Don Tulio Febres Cordero'), '2026-11-03 08:30', '2026-11-20',
        'Hueco profundo en el canal derecho, frente a la plaza Milla.', 'medio', v_numero);
    CALL sp_validar_incidencia(v_numero, 'G-20000102-3');
    CALL sp_cerrar_incidencia(v_numero, 'G-20000102-3', '2026-11-18');

    -- 2. guia, la valida Cormetur, sigue activa
    v_numero := NULL;
    CALL sp_reportar_incidencia(dato_usuario('RTN-MER-0001'), dato_afectado_hito('Teleférico Mukumbarí'), '2026-11-25 10:00', '2026-12-05',
        'Falla eléctrica en la estación Barinitas; el servicio está detenido.', 'crítico', v_numero);
    CALL sp_validar_incidencia(v_numero, 'G-20000102-3');

    -- 3. institucion (nace confirmada, R17) y se prorroga
    v_numero := NULL;
    CALL sp_reportar_incidencia(dato_usuario('G-20000001-0'), dato_afectado_hito('Catedral de Caracas'), '2026-10-01 09:00', '2026-11-30',
        'Trabajos de restauración en la fachada; acceso restringido por la puerta lateral.', 'bajo', v_numero);
    CALL sp_prorrogar_incidencia(v_numero, '2027-01-31', 'Retraso en la llegada de materiales de restauración.');

    -- 4. visitante, nadie la valida y ya paso su fecha (sale en fn_incidencias_vencidas, R11)
    v_numero := NULL;
    CALL sp_reportar_incidencia(dato_usuario('X98765432'), dato_afectado_hito('Parque Los Caobos'), '2026-11-12 18:00', '2026-11-26',
        'Poca iluminación en los caminos internos después de las 6 pm.', 'bajo', v_numero);

    -- 5. alcaldia (confirmada) y la misma alcaldia la cierra
    v_numero := NULL;
    CALL sp_reportar_incidencia(dato_usuario('G-20000203-6'), dato_afectado_via('Avenida Los Médanos'), '2026-11-08 07:00', '2026-11-12',
        'Acumulación de arena en la calzada por los vientos.', 'medio', v_numero);
    CALL sp_cerrar_incidencia(v_numero, 'G-20000203-6', '2026-11-11');

    -- 6. visitante, preliminar y vigente
    v_numero := NULL;
    CALL sp_reportar_incidencia(dato_usuario('C55511122'), dato_afectado_hito('Parque Nacional Médanos de Coro'), '2026-11-20 16:00', '2026-12-20',
        'Señalización deteriorada en la entrada principal.', 'bajo', v_numero);

    -- 7. guia, la valida el IPC; la avenida esta en cierre total
    v_numero := NULL;
    CALL sp_reportar_incidencia(dato_usuario('RTN-DC-0002'), dato_afectado_via('Avenida México'), '2026-11-01 07:30', '2026-12-15',
        'Cierre total por obras del colector; desvío por la avenida Libertador.', 'crítico', v_numero);
    CALL sp_validar_incidencia(v_numero, 'G-20000001-0');

    -- 8. visitante, la valida y la cierra Cormetur
    v_numero := NULL;
    CALL sp_reportar_incidencia(dato_usuario('DE7654321'), dato_afectado_hito('Laguna de Mucubají'), '2026-11-15 10:00', '2026-11-25',
        'Sendero resbaloso por las lluvias, sin barandas en la bajada.', 'medio', v_numero);
    CALL sp_validar_incidencia(v_numero, 'G-20000102-3');
    CALL sp_cerrar_incidencia(v_numero, 'G-20000102-3', '2026-11-24');
END;
$$;

-- una notificacion ya leida
CALL sp_marcar_leida(1);


-- ===== Comprobacion: ninguna tabla vacia =====

DROP FUNCTION dato_hito, dato_punto_hito, dato_punto_parada, dato_ruta, dato_evaluable_ruta, dato_categoria,
              dato_via, dato_afectado_hito, dato_afectado_via, dato_usuario, dato_validador;

-- cuenta las filas de cada tabla (query_to_xml permite contar una tabla cuyo nombre esta en una columna)
SELECT table_name AS tabla,
       (xpath('/row/n/text()', query_to_xml(format('SELECT count(*) AS n FROM %I', table_name), false, true, '')))[1]::text::integer AS filas
FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
ORDER BY filas, tabla;


-- ===== Pruebas que DEBEN fallar =====
-- Quitar el comentario de una en una para mostrarlas en la defensa. Los numeros son los ids que
-- quedan despues de correr este script en una base vacia.

-- R9: el administrador (id_usuario 23) no puede reportar incidencias
-- CALL sp_reportar_incidencia(23, 1, '2026-11-30 10:00', '2026-12-05', 'prueba', 'bajo');
-- R12: Maria Fernanda ya evaluo la ruta Centro historico de Merida (id_evaluable 22)
-- CALL sp_evaluar('cédula', '18456789', 22, 1, 1, 'otra vez');
-- R13: una credencial de un hito y un servicio a la vez
-- CALL sp_comprar_credencial('cédula', '18456789', '2027-01-10 10:00', 1, 5, 1, 'Almuerzo falconiano');
-- R14: canje fuera del horario del hito (el Panteon Nacional, id 13, abre a las 9:00)
-- DO $$ DECLARE c VARCHAR; BEGIN CALL sp_comprar_credencial('cédula', '15678901', '2026-12-15 07:00', 1, 5, 13, NULL, c); CALL sp_canjear_credencial(c, 2, '2026-12-15 07:00'); END $$;
-- T5: una ruta con un solo punto
-- CALL sp_crear_ruta_fija('Mérida', 'Libertador', 'Ruta mala', 30, '08:00', 'bajo', ARRAY[1], ARRAY[1], ARRAY[0], ARRAY[0]);
-- R5: el primer hito de la ruta (Plaza Bolivar de Merida) fuera de su municipio (Miranda)
-- CALL sp_crear_ruta_fija('Falcón', 'Miranda', 'Ruta mala', 30, '08:00', 'bajo', ARRAY[1], ARRAY[1, 2], ARRAY[0, 5], ARRAY[0, 1]);
-- R18: un hito de libre acceso con horarios
-- CALL sp_crear_hito('Mérida', 'Libertador', 'Milla', 'Hito malo', 'disponible', true, 'buena', 8.6, -71.1, 1600, NULL, 1, ARRAY[1], ARRAY['lunes'], ARRAY['08:00']::time[], ARRAY['12:00']::time[]);
-- R6: activar una parada con todas sus vias en cierre total (vias 9 y 10)
-- CALL sp_modificar_parada('MET-L1-BA', 'Metro Bellas Artes', 'metro', 0.50, 'accesible con rampa', 10.499, -66.894, 884, '05:30', '23:00', 'activa', 4, 1000, true, true, true, true, false, false, ARRAY[9, 10]);
-- R16: cerrar la incidencia 2 con una institucion que no la valido ni la genero
-- CALL sp_cerrar_incidencia(2, 'G-20000203-6');
-- R10: confirmar una incidencia sin que la valide una institucion (como postgres, sin pasar por los procedimientos)
-- UPDATE incidencia SET estado_verificacion = 'confirmado' WHERE numero_reporte = 4;
-- T12: el usuario 1 (visitante) no puede ser tambien guia
-- UPDATE guia SET id_usuario = 1 WHERE registro_turistico_nacional = 'RTN-MER-0001';
