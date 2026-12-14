SET NAMES utf8mb4;
DROP DATABASE IF EXISTS esports_torneos;
CREATE DATABASE esports_torneos
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE esports_torneos;

-- ============================================================================
-- 1. TABLA: videojuego
-- ============================================================================
CREATE TABLE videojuego (
    juego_id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE,
    genero VARCHAR(50) NOT NULL,
    max_jugadores_equipo INT NOT NULL,
    formato_puntuacion VARCHAR(60) NOT NULL,
    CONSTRAINT chk_max_jugadores CHECK (max_jugadores_equipo > 0)
) ENGINE=InnoDB;

-- ============================================================================
-- 2. TABLA: torneo
-- ============================================================================
CREATE TABLE torneo (
    torneo_id INT AUTO_INCREMENT PRIMARY KEY,
    juego_id INT NOT NULL,
    nombre VARCHAR(120) NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE NOT NULL,
    premio_total DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    estado ENUM('PROGRAMADO', 'EN_CURSO', 'FINALIZADO', 'CANCELADO') NOT NULL DEFAULT 'PROGRAMADO',
    CONSTRAINT fk_torneo_videojuego
        FOREIGN KEY (juego_id) REFERENCES videojuego(juego_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_fechas_torneo CHECK (fecha_fin >= fecha_inicio),
    CONSTRAINT chk_premio_torneo CHECK (premio_total >= 0)
) ENGINE=InnoDB;

-- ============================================================================
-- 3. TABLA: equipo 
-- ============================================================================
CREATE TABLE equipo (
    equipo_id INT AUTO_INCREMENT PRIMARY KEY,
    juego_id INT NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    tag VARCHAR(10) NOT NULL,
    fecha_fundacion DATE NOT NULL,
    universidad VARCHAR(120) NOT NULL,
    CONSTRAINT uq_equipo_nombre_juego UNIQUE (nombre, juego_id),
    CONSTRAINT fk_equipo_videojuego
        FOREIGN KEY (juego_id) REFERENCES videojuego(juego_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================================
-- 4. TABLA: jugador
-- ============================================================================
CREATE TABLE jugador (
    jugador_id INT AUTO_INCREMENT PRIMARY KEY,
    nickname VARCHAR(50) NOT NULL UNIQUE,
    nombre_real VARCHAR(120) NOT NULL,
    correo VARCHAR(120) NOT NULL UNIQUE,
    pais VARCHAR(60) NOT NULL DEFAULT 'Colombia',
    fecha_nacimiento DATE NOT NULL
) ENGINE=InnoDB;

-- ============================================================================
-- 5. TABLA: equipo_jugador (Relación N:M entre equipo y jugador)
-- ============================================================================
CREATE TABLE equipo_jugador (
    equipo_id INT NOT NULL,
    jugador_id INT NOT NULL,
    rol_juego VARCHAR(40) NOT NULL,
    es_titular BOOLEAN NOT NULL DEFAULT TRUE,
    fecha_ingreso DATE NOT NULL,
    estado ENUM('ACTIVO', 'SUPLENTE', 'INACTIVO') NOT NULL DEFAULT 'ACTIVO',
    PRIMARY KEY (equipo_id, jugador_id),
    CONSTRAINT fk_ej_equipo
        FOREIGN KEY (equipo_id) REFERENCES equipo(equipo_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_ej_jugador
        FOREIGN KEY (jugador_id) REFERENCES jugador(jugador_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================================
-- 6. TABLA: inscripcion (Relación N:M entre torneo y equipo)
-- ============================================================================
CREATE TABLE inscripcion (
    inscripcion_id INT AUTO_INCREMENT PRIMARY KEY,
    torneo_id INT NOT NULL,
    equipo_id INT NOT NULL,
    fecha_pago DATETIME NULL,
    monto_pagado DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    estado_pago ENUM('PENDIENTE', 'PAGADO', 'EXENTO', 'RECHAZADO') NOT NULL DEFAULT 'PENDIENTE',
    puntos_acumulados INT NOT NULL DEFAULT 0,
    CONSTRAINT uq_inscripcion_torneo_equipo UNIQUE (torneo_id, equipo_id),
    CONSTRAINT fk_inscripcion_torneo
        FOREIGN KEY (torneo_id) REFERENCES torneo(torneo_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_inscripcion_equipo
        FOREIGN KEY (equipo_id) REFERENCES equipo(equipo_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_monto_pagado CHECK (monto_pagado >= 0)
) ENGINE=InnoDB;

-- ============================================================================
-- 7. TABLA: partida
-- ============================================================================
CREATE TABLE partida (
    partida_id INT AUTO_INCREMENT PRIMARY KEY,
    torneo_id INT NOT NULL,
    equipo_local_id INT NOT NULL,
    equipo_visitante_id INT NOT NULL,
    fecha_hora DATETIME NOT NULL,
    fase VARCHAR(50) NOT NULL,
    puntaje_local INT NOT NULL DEFAULT 0,
    puntaje_visitante INT NOT NULL DEFAULT 0,
    ganador_id INT NULL,
    estado ENUM('PROGRAMADA', 'EN_VIVO', 'FINALIZADA', 'CANCELADA') NOT NULL DEFAULT 'PROGRAMADA',
    CONSTRAINT fk_partida_torneo
        FOREIGN KEY (torneo_id) REFERENCES torneo(torneo_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_partida_local
        FOREIGN KEY (equipo_local_id) REFERENCES equipo(equipo_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_partida_visitante
        FOREIGN KEY (equipo_visitante_id) REFERENCES equipo(equipo_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_partida_ganador
        FOREIGN KEY (ganador_id) REFERENCES equipo(equipo_id)
        ON UPDATE RESTRICT ON DELETE SET NULL,
    CONSTRAINT chk_equipos_distintos CHECK (equipo_local_id <> equipo_visitante_id)
) ENGINE=InnoDB;

-- ============================================================================
-- 8. TABLA: estadistica_partida
-- ============================================================================
CREATE TABLE estadistica_partida (
    estadistica_id INT AUTO_INCREMENT PRIMARY KEY,
    partida_id INT NOT NULL,
    jugador_id INT NOT NULL,
    kills INT NOT NULL DEFAULT 0,
    deaths INT NOT NULL DEFAULT 0,
    assists INT NOT NULL DEFAULT 0,
    mvp BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT uq_estadistica_partida_jugador UNIQUE (partida_id, jugador_id),
    CONSTRAINT fk_est_partida
        FOREIGN KEY (partida_id) REFERENCES partida(partida_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_est_jugador
        FOREIGN KEY (jugador_id) REFERENCES jugador(jugador_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_kda_no_negativo CHECK (kills >= 0 AND deaths >= 0 AND assists >= 0)
) ENGINE=InnoDB;

-- ============================================================================
-- ÍNDICES ADICIONALES 
-- ============================================================================
-- 1. Acelera la generación de tablas de posiciones ordenando puntos por torneo
CREATE INDEX idx_inscripcion_torneo_puntos
    ON inscripcion (torneo_id, puntos_acumulados DESC);

-- 2. Acelera el filtrado y agrupación de videojuegos por género y tamaño de equipo
CREATE INDEX idx_videojuego_genero_jugadores
    ON videojuego (genero, max_jugadores_equipo);

-- 3. Acelera búsquedas y agrupaciones de equipos por universidad
CREATE INDEX idx_equipo_universidad
    ON equipo (universidad);

-- ============================================================================
-- 1. VIDEOJUEGOS (10)
-- ============================================================================
INSERT INTO videojuego (nombre, genero, max_jugadores_equipo, formato_puntuacion) VALUES
('Marvel Rivals', 'Hero Shooter', 6, 'Mejor de 3 mapas'),
('League of Legends', 'MOBA', 5, 'Mejor de 3 partidas'),
('Valorant', 'Tactical Shooter', 5, 'Mejor de 24 rondas'),
('Counter-Strike 2', 'Tactical Shooter', 5, 'MR12 (13 rondas)'),
('Rocket League', 'Deportes Vehiculares', 3, 'Mejor de 5 partidos'),
('Overwatch 2', 'Hero Shooter', 5, 'Mejor de 3 mapas'),
('Dota 2', 'MOBA', 5, 'Mejor de 3 partidas'),
('Rainbow Six Siege', 'Tactical Shooter', 5, 'Mejor de 12 rondas'),
('Apex Legends', 'Battle Royale', 3, 'Puntos por posición y kills'),
('EA Sports FC 26', 'Deportes', 1, 'Ida y vuelta');

-- ============================================================================
-- 2. TORNEOS (10 finalizados y 1 programado)
-- ============================================================================
INSERT INTO torneo (juego_id, nombre, fecha_inicio, fecha_fin, premio_total, estado) VALUES
(1, 'Copa Universitaria Marvel Rivals 2026-II', '2026-09-01', '2026-10-15', 8000000.00, 'FINALIZADO'),
(2, 'Liga Nacional Universitaria LoL 2026', '2026-08-15', '2026-10-30', 12000000.00, 'FINALIZADO'),
(3, 'Torneo Interuniversitario Valorant Bogotá', '2026-09-10', '2026-10-20', 6000000.00, 'FINALIZADO'),
(4, 'CS2 Campus Championship Colombia', '2026-10-01', '2026-11-10', 7500000.00, 'FINALIZADO'),
(5, 'Rocket League Copa Andes - UNAL', '2026-07-01', '2026-07-30', 3000000.00, 'FINALIZADO'),
(6, 'Overwatch 2 University Clash', '2026-06-01', '2026-06-28', 4000000.00, 'FINALIZADO'),
(7, 'Dota 2 Copa Ingeniería Nacional', '2026-10-12', '2026-11-18', 5500000.00, 'FINALIZADO'),
(8, 'R6 Siege Torneos Universitarios', '2026-08-20', '2026-09-25', 4500000.00, 'FINALIZADO'),
(9, 'Apex Legends Copa Colombia U', '2026-11-01', '2026-11-20', 4200000.00, 'FINALIZADO'),
(10, 'EA FC 26 Supercopa Universitaria', '2026-09-15', '2026-10-05', 3500000.00, 'FINALIZADO'),
(1, 'Copa Universitaria Marvel Rivals 2027-I', '2027-03-01', '2027-04-15', 9000000.00, 'PROGRAMADO');

-- ============================================================================
-- 3. EQUIPOS 
-- ============================================================================
INSERT INTO equipo (juego_id, nombre, tag, fecha_fundacion, universidad) VALUES
-- Juego 1: Marvel Rivals (IDs 1..4)
(1, 'Noctua Owls', 'NOCT', '2021-03-15', 'Universidad Nacional de Colombia'),
(1, 'Cerberos Esports', 'CRB', '2020-08-10', 'Universidad de los Andes'),
(1, 'Lobo Esports', 'LOBO', '2021-05-20', 'Pontificia Universidad Javeriana'),
(1, 'EAFIT Titans', 'EAFT', '2022-02-11', 'Universidad EAFIT'),

-- Juego 2: League of Legends (IDs 5..8)
(2, 'Noctua Owls LoL', 'NOCT', '2020-02-10', 'Universidad Nacional de Colombia'),
(2, 'Lobo Esports LoL', 'LOBO', '2020-06-15', 'Pontificia Universidad Javeriana'),
(2, 'UdeA Cóndores LoL', 'UDEA', '2021-09-01', 'Universidad de Antioquia'),
(2, 'Sabana Knights LoL', 'SABK', '2021-11-03', 'Universidad de La Sabana'),

-- Juego 3: Valorant (IDs 9..12)
(3, 'Rosario Eagles', 'ROSE', '2022-06-14', 'Universidad del Rosario'),
(3, 'Univalle Dragons', 'UVDR', '2021-07-22', 'Universidad del Valle'),
(3, 'Externado Phoenix', 'EXTP', '2022-08-19', 'Universidad Externado de Colombia'),
(3, 'Uninorte Sharks', 'UNIN', '2022-04-18', 'Universidad del Norte'),

-- Juego 4: Counter-Strike 2 (IDs 13..16)
(4, 'EAFIT Titans CS2', 'EAFT', '2021-04-10', 'Universidad EAFIT'),
(4, 'UdeA Cóndores CS2', 'UDEA', '2021-09-05', 'Universidad de Antioquia'),
(4, 'UIS Bucaros CS2', 'UISB', '2021-10-12', 'Universidad Industrial de Santander'),
(4, 'Distrital Hackers CS2', 'UDIS', '2020-11-25', 'Universidad Distrital Francisco José de Caldas'),

-- Juego 5: Rocket League (IDs 17..20)
(5, 'Sabana Knights RL', 'SABK', '2021-11-10', 'Universidad de La Sabana'),
(5, 'Externado Phoenix RL', 'EXTP', '2022-08-22', 'Universidad Externado de Colombia'),
(5, 'Noctua Owls RL', 'NOCT', '2022-03-18', 'Universidad Nacional de Colombia'),
(5, 'Cerberos RL', 'CRB', '2021-09-14', 'Universidad de los Andes'),

-- Juego 6: Overwatch 2 (IDs 21..24)
(6, 'Uninorte Sharks OW', 'UNIN', '2022-04-20', 'Universidad del Norte'),
(6, 'UIS Bucaros OW', 'UISB', '2021-10-15', 'Universidad Industrial de Santander'),
(6, 'UPB Guardians', 'UPBG', '2022-01-17', 'Universidad Pontificia Bolivariana'),
(6, 'ICESI Wolves OW', 'ICES', '2021-06-30', 'Universidad Icesi'),

-- Juego 7: Dota 2 (IDs 25..28)
(7, 'Distrital Hackers Dota', 'UDIS', '2020-11-28', 'Universidad Distrital Francisco José de Caldas'),
(7, 'UPB Ancient', 'UPBA', '2022-01-19', 'Universidad Pontificia Bolivariana'),
(7, 'Noctua Owls Dota', 'NOCT', '2021-08-05', 'Universidad Nacional de Colombia'),
(7, 'UdeA Cóndores Dota', 'UDEA', '2021-09-12', 'Universidad de Antioquia'),

-- Juego 8: Rainbow Six Siege (IDs 29..32)
(8, 'ICESI Wolves R6', 'ICES', '2021-07-02', 'Universidad Icesi'),
(8, 'Utadeo Krakens', 'UTAD', '2022-09-09', 'Universidad Jorge Tadeo Lozano'),
(8, 'Rosario Tactical', 'ROST', '2022-06-20', 'Universidad del Rosario'),
(8, 'Univalle Breach', 'UVBR', '2021-08-11', 'Universidad del Valle'),

-- Juego 9: Apex Legends (IDs 33..36)
(9, 'UNAB Leopards', 'UNAB', '2022-03-04', 'Universidad Autónoma de Bucaramanga'),
(9, 'Caldas Volcanos', 'UCAL', '2021-12-01', 'Universidad de Caldas'),
(9, 'UTP Risaralda', 'UTPR', '2022-05-14', 'Universidad Tecnológica de Pereira'),
(9, 'Cesa Lions Apex', 'CESA', '2022-07-21', 'Colegio de Estudios Superiores de Administración'),

-- Juego 10: EA Sports FC 26 (IDs 37..40)
(10, 'Tecnológica Pereira FC', 'UTPF', '2022-05-16', 'Universidad Tecnológica de Pereira'),
(10, 'Cesa Lions FC', 'CESF', '2022-07-25', 'Colegio de Estudios Superiores de Administración'),
(10, 'Noctua Owls FC', 'NOCT', '2022-02-14', 'Universidad Nacional de Colombia'),
(10, 'Javeriana Strikers', 'JAVS', '2021-10-08', 'Pontificia Universidad Javeriana');

-- ============================================================================
-- 4. JUGADORES 
-- ============================================================================
INSERT INTO jugador (nickname, nombre_real, correo, pais, fecha_nacimiento) VALUES
-- Marvel Rivals: Equipo 1 Noctua Owls (1..6)
('Noctua_Búho', 'Mateo Restrepo', 'mrestrepo@unal.edu.co', 'Colombia', '2003-04-12'),
('SombraUN', 'Camila Hernández', 'chernandez@unal.edu.co', 'Colombia', '2004-08-23'),
('ValkiriaBog', 'Sebastián Gómez', 'sgomez@unal.edu.co', 'Colombia', '2002-11-05'),
('KronoX', 'Valentina Torres', 'vtorres@unal.edu.co', 'Colombia', '2004-01-19'),
('AegisUNAL', 'Daniel Martínez', 'dmartinez@unal.edu.co', 'Colombia', '2003-07-30'),
('NovaStrike', 'Julián Rojas', 'jrojas@unal.edu.co', 'Colombia', '2005-02-14'),
-- Marvel Rivals: Equipo 2 Cerberos Esports (7..12)
('AndesWolf', 'Nicolás Pardo', 'npardo@uniandes.edu.co', 'Colombia', '2003-05-10'),
('CerberoPrime', 'Mariana Duarte', 'mduarte@uniandes.edu.co', 'Colombia', '2004-03-14'),
('MonserrateAim', 'Lucas Andrade', 'landrade@uniandes.edu.co', 'Colombia', '2002-09-21'),
('ChorroShield', 'Elena Salcedo', 'esalcedo@uniandes.edu.co', 'Colombia', '2004-11-02'),
('FeniciaHeal', 'Samuel Cárdenas', 'scardenas@uniandes.edu.co', 'Colombia', '2003-06-18'),
('BoboTank', 'David Mejía', 'dmejia@uniandes.edu.co', 'Colombia', '2003-12-09'),
-- Marvel Rivals: Equipo 3 Lobo Esports (13..18)
('JaveHunter', 'Sofía Morales', 'smorales@javeriana.edu.co', 'Colombia', '2004-09-17'),
('LoboAlfa', 'Carlos Andrés Peña', 'capena@javeriana.edu.co', 'Colombia', '2003-01-22'),
('JaveCleric', 'Valeria Ríos', 'vrios@javeriana.edu.co', 'Colombia', '2004-05-30'),
('XaverianDuel', 'Felipe Ospina', 'fospina@javeriana.edu.co', 'Colombia', '2003-08-11'),
('TunjuelitoTank', 'Natalia Castro', 'ncastro@javeriana.edu.co', 'Colombia', '2004-02-19'),
('LoboStrategist', 'Andrés Sarmiento', 'asarmiento@javeriana.edu.co', 'Colombia', '2002-10-27'),
-- Marvel Rivals: Equipo 4 EAFIT Titans (19..24)
('MedalloCarry', 'Tomás Vélez', 'tvelez@eafit.edu.co', 'Colombia', '2002-12-01'),
('PobladoAWP', 'Simón Arango', 'sarango@eafit.edu.co', 'Colombia', '2003-03-17'),
('TitanClutch', 'Manuela Zapata', 'mzapata@eafit.edu.co', 'Colombia', '2004-07-25'),
('AburraVanguard', 'Camilo Restrepo', 'crestrepo@eafit.edu.co', 'Colombia', '2003-04-04'),
('EnvigadoHeal', 'Laura Montoya', 'lmontoya@eafit.edu.co', 'Colombia', '2004-11-15'),
('TitanStorm', 'Juan José Gil', 'jjgil@eafit.edu.co', 'Colombia', '2003-09-02'),

-- LoL: Equipo 5 Noctua Owls LoL (25..27)
('LeónDeGreiff', 'Andrés Felipe Castro', 'afcastro@unal.edu.co', 'Colombia', '2002-07-11'),
('CheViveMid', 'Laura Sofía Benítez', 'lsbenitez@unal.edu.co', 'Colombia', '2004-02-27'),
('FreudSupport', 'Juan Esteban Ortiz', 'jeortiz@unal.edu.co', 'Colombia', '2003-09-15'),
-- LoL: Equipo 6 Lobo Esports LoL (28..30)
('JaveBaron', 'Santiago Lozano', 'slozano@javeriana.edu.co', 'Colombia', '2003-06-14'),
('IgnacioMid', 'Camila Pardo', 'cpardo@javeriana.edu.co', 'Colombia', '2004-01-28'),
('LoboWard', 'Diego Fernando Ruiz', 'dfruiz@javeriana.edu.co', 'Colombia', '2002-11-19'),
-- LoL: Equipo 7 UdeA Cóndores LoL (31..33)
('PaisaTank', 'Laura Quintero', 'lquintero@udea.edu.co', 'Colombia', '2003-03-28'),
('AlmaMaterMid', 'Jhonatan Restrepo', 'jrestrepo@udea.edu.co', 'Colombia', '2002-05-14'),
('CondorBot', 'Esteban Giraldo', 'egiraldo@udea.edu.co', 'Colombia', '2003-11-09'),
-- LoL: Equipo 8 Sabana Knights LoL (34..36)
('SabanaTop', 'Felipe Castro', 'fcastro@unisabana.edu.co', 'Colombia', '2004-02-11'),
('ChiaJungler', 'Nicolás Forero', 'nforero@unisabana.edu.co', 'Colombia', '2003-08-19'),
('PuenteSupport', 'Catalina Acosta', 'cacosta@unisabana.edu.co', 'Colombia', '2004-10-03'),

-- Valorant: Equipo 9 Rosario Eagles (37..39)
('RosarioAim', 'Santiago Díaz', 'sdiaz@urosario.edu.co', 'Colombia', '2003-01-25'),
('ClaustroSmoke', 'Daniela Navarro', 'dnavarro@urosario.edu.co', 'Colombia', '2004-04-08'),
('QuintaFlash', 'Miguel Ángel Lozano', 'malozano@urosario.edu.co', 'Colombia', '2002-12-19'),
-- Valorant: Equipo 10 Univalle Dragons (40..42)
('CaliFlash', 'Mariana Silva', 'msilva@correounivalle.edu.co', 'Colombia', '2003-10-15'),
('SalsaVandal', 'Cristian Camilo Mora', 'ccmora@correounivalle.edu.co', 'Colombia', '2002-08-04'),
('MelendezSage', 'Tatiana Escobar', 'tescobar@correounivalle.edu.co', 'Colombia', '2004-06-12'),
-- Valorant: Equipo 11 Externado Phoenix (43..45)
('ExternadoFly', 'Valeria Ortiz', 'vortiz@uexternado.edu.co', 'Colombia', '2003-07-19'),
('CandelariaReyna', 'Sergio Pardo', 'spardo@uexternado.edu.co', 'Colombia', '2002-11-28'),
('PhoenixOmen', 'Andrea Belalcázar', 'abelalcazar@uexternado.edu.co', 'Colombia', '2004-01-14'),
-- Valorant: Equipo 12 Uninorte Sharks (46..48)
('CaribeShot', 'Andrés Mendoza', 'amendoza@uninorte.edu.co', 'Colombia', '2004-06-09'),
('CurrambaJett', 'José Luis Barros', 'jlbarros@uninorte.edu.co', 'Colombia', '2003-02-05'),
('TiburonCypher', 'María José De la Hoz', 'mjdelahoz@uninorte.edu.co', 'Colombia', '2004-09-11'),

-- CS2: Equipo 13 EAFIT Titans CS2 (49..51)
('MedalloSniper', 'Mateo Londoño', 'mlondono@eafit.edu.co', 'Colombia', '2003-07-12'),
('EAFITEntry', 'Sara Cristina Echavarría', 'sechavarria@eafit.edu.co', 'Colombia', '2004-08-30'),
('TitanIGL', 'Alejandro Vélez', 'avelez@eafit.edu.co', 'Colombia', '2002-09-14'),
-- CS2: Equipo 14 UdeA Cóndores CS2 (52..54)
('UdeAAWP', 'Kevin Morales', 'kmorales@udea.edu.co', 'Colombia', '2003-01-30'),
('AntioquiaRifle', 'Daniela Gómez', 'dgomez@udea.edu.co', 'Colombia', '2004-05-18'),
('CondorClutch', 'Sebastián Ortiz', 'sortiz@udea.edu.co', 'Colombia', '2002-11-22'),
-- CS2: Equipo 15 UIS Bucaros CS2 (55..57)
('HormigaPro', 'Paula Rincón', 'princon@uis.edu.co', 'Colombia', '2002-09-30'),
('BucaroAK47', 'Óscar Javier Mantilla', 'ojmantilla@uis.edu.co', 'Colombia', '2003-04-21'),
('SantanderSmoke', 'Lucía Fernanda Serrano', 'lfserrano@uis.edu.co', 'Colombia', '2004-12-07'),
-- CS2: Equipo 16 Distrital Hackers CS2 (58..60)
('UDistritalGG', 'Kevin Suárez', 'ksuarez@udistrital.edu.co', 'Colombia', '2003-11-14'),
('MacarenaDEagle', 'Brayan Stiven Niño', 'bsnino@udistrital.edu.co', 'Colombia', '2002-06-18'),
('CaldasFlash', 'Angie Paola Cárdenas', 'apcardenas@udistrital.edu.co', 'Colombia', '2004-03-29'),

-- Rocket League: Equipo 17..20 (61..72)
('SabanaRider', 'Luis Carlos Pérez', 'lperez@unisabana.edu.co', 'Colombia', '2004-03-11'),
('ChiaAerial', 'Valeria Torres', 'vtorres@unisabana.edu.co', 'Colombia', '2003-08-29'),
('PuenteSave', 'Julián David Rojas', 'jdrojas@unisabana.edu.co', 'Colombia', '2004-10-13'),
('ExternadoBoost', 'Camilo Ramírez', 'cramirez@uexternado.edu.co', 'Colombia', '2003-04-19'),
('ChorroFlip', 'Sofía Mendoza', 'smendoza@uexternado.edu.co', 'Colombia', '2004-09-02'),
('PhoenixGoal', 'Andrés Felipe Gil', 'afgil@uexternado.edu.co', 'Colombia', '2002-12-24'),
('NoctuaRocket', 'Daniel Alejandro Ruiz', 'daruiz@unal.edu.co', 'Colombia', '2003-05-17'),
('UNALFreestyle', 'Mariana Córdoba', 'mcordoba@unal.edu.co', 'Colombia', '2004-07-08'),
('BúhoKeeper', 'Simón Castro', 'scastro@unal.edu.co', 'Colombia', '2003-01-29'),
('AndesStriker', 'Tomás Salgado', 'tsalgado@uniandes.edu.co', 'Colombia', '2003-11-05'),
('CerberoWall', 'Laura Vargas', 'lvargas@uniandes.edu.co', 'Colombia', '2004-02-16'),
('UniandesDemo', 'Mateo Pinzón', 'mpinzon@uniandes.edu.co', 'Colombia', '2002-08-21'),

-- Overwatch 2: Equipo 21..24 (73..84)
('BarranquillaDPS', 'Carlos Alberto Ruiz', 'cruiz@uninorte.edu.co', 'Colombia', '2003-06-14'),
('UninorteReinhardt', 'Natalia Ospina', 'nospina@uninorte.edu.co', 'Colombia', '2004-04-22'),
('CaribeLucio', 'David Esteban Mora', 'demora@uninorte.edu.co', 'Colombia', '2003-09-30'),
('UISTracer', 'María Camila Díaz', 'mcdiaz@uis.edu.co', 'Colombia', '2004-01-12'),
('BucaroWinston', 'Jorge Andrés León', 'jleon@uis.edu.co', 'Colombia', '2002-10-07'),
('SantanderKiriko', 'Valentina Suárez', 'vsuarez@uis.edu.co', 'Colombia', '2003-12-19'),
('UPBMaster', 'Isabella Mejía', 'imejia@upb.edu.co', 'Colombia', '2004-04-03'),
('LaurelesPharah', 'Sebastián Arango', 'sarango@upb.edu.co', 'Colombia', '2003-02-28'),
('UPBZenyatta', 'Camila Montoya', 'cmontoya@upb.edu.co', 'Colombia', '2004-08-15'),
('IcesiGhost', 'Juan Pablo Rojas', 'jprojas@icesi.edu.co', 'Colombia', '2003-08-27'),
('PanceDVa', 'Alejandro Caicedo', 'acaicedo@icesi.edu.co', 'Colombia', '2002-10-16'),
('LoboMoira', 'Valentina Orozco', 'vorozco@icesi.edu.co', 'Colombia', '2004-05-04'),

-- Dota 2: Equipo 25..28 (85..96)
('DistritalCarry', 'Cristian Camilo Rojas', 'ccrojas@udistrital.edu.co', 'Colombia', '2003-03-14'),
('UDInvoker', 'Paula Andrea Silva', 'pasilva@udistrital.edu.co', 'Colombia', '2004-07-21'),
('HackersRoshan', 'Luis Miguel Torres', 'lmtorres@udistrital.edu.co', 'Colombia', '2002-11-08'),
('UPBAncient', 'Nicolás Giraldo', 'ngiraldo@upb.edu.co', 'Colombia', '2003-05-25'),
('MedellinPudge', 'Sofía Zapata', 'szapata@upb.edu.co', 'Colombia', '2004-09-10'),
('BolivarianaWard', 'Daniel Restrepo', 'drestrepo@upb.edu.co', 'Colombia', '2003-01-17'),
('NoctuaDota', 'Andrés Mauricio Peña', 'ampena@unal.edu.co', 'Colombia', '2002-08-03'),
('UNALStorm', 'Gabriela Morales', 'gmorales@unal.edu.co', 'Colombia', '2004-04-29'),
('CiudadUOracle', 'Felipe Córdoba', 'fcordoba@unal.edu.co', 'Colombia', '2003-10-12'),
('UdeADota', 'Tomás Quintero', 'tquintero@udea.edu.co', 'Colombia', '2003-06-06'),
('AntioquiaRubick', 'Mariana Vélez', 'mvelez@udea.edu.co', 'Colombia', '2004-02-14'),
('CondorAegis', 'Santiago Londoño', 'slondono@udea.edu.co', 'Colombia', '2002-12-30'),

-- Rainbow Six, Apex y EA FC 26 titulares iniciales: Equipos 29..40 (97..108)
('IcesiAsh', 'Juan Sebastián Mora', 'jsmora@icesi.edu.co', 'Colombia', '2003-07-04'),
('TadeoSniper', 'Natalia Vargas', 'nvargas@utadeo.edu.co', 'Colombia', '2004-05-22'),
('RosarioTachanka', 'Carlos Eduardo Gil', 'cegil@urosario.edu.co', 'Colombia', '2003-09-18'),
('UnivalleThermite', 'Laura Vanessa Díaz', 'lvdiaz@correounivalle.edu.co', 'Colombia', '2004-03-07'),
('UNABClaw', 'Diego Ramírez', 'dramirez@unab.edu.co', 'Colombia', '2002-10-08'),
('ManizalesFire', 'Gabriela Toro', 'gtoro@ucaldas.edu.co', 'Colombia', '2003-12-16'),
('UTPWraith', 'Andrés Camilo Ortiz', 'acortiz@utp.edu.co', 'Colombia', '2003-04-25'),
('CesaPathfinder', 'Valentina León', 'vleon@cesa.edu.co', 'Colombia', '2004-08-11'),
('PereiraGoal', 'Alejandro Gil', 'agil@utp.edu.co', 'Colombia', '2004-01-07'),
('CesaStriker', 'Daniela León', 'dleon@cesa.edu.co', 'Colombia', '2003-06-29'),
('NoctuaFifa', 'Juan Camilo Mendoza', 'jcmendoza@unal.edu.co', 'Colombia', '2003-02-02'),
('JaverianaTen', 'Mateo Benítez', 'mbenitez@javeriana.edu.co', 'Colombia', '2004-06-15'),

-- Ampliación Rainbow Six Siege: Equipos 29..32 (109..116)
('IcesiThermite', 'Camila Andrea Gómez', 'cagomez@icesi.edu.co', 'Colombia', '2003-04-18'),
('PanceValkyrie', 'Santiago Muñoz', 'smunoz@icesi.edu.co', 'Colombia', '2004-08-12'),
('CentroBandit', 'Laura Daniela Ruiz', 'ldruiz@utadeo.edu.co', 'Colombia', '2003-02-27'),
('TadeoHibana', 'Andrés Felipe Castro', 'afcastro@utadeo.edu.co', 'Colombia', '2002-11-19'),
('QuintaJager', 'Valeria Morales', 'vmorales@urosario.edu.co', 'Colombia', '2004-06-05'),
('ClaustroSledge', 'Juan David Herrera', 'jdherrera@urosario.edu.co', 'Colombia', '2003-09-23'),
('MelendezMute', 'Natalia Ospina', 'nospina@correounivalle.edu.co', 'Colombia', '2003-12-14'),
('CaliTwitch', 'Cristian Camilo Pérez', 'ccperez@correounivalle.edu.co', 'Colombia', '2002-07-30'),

-- Ampliación Apex Legends: Equipos 33..36 (117..124)
('CabeceraValk', 'Sofía Alejandra Ortiz', 'saortiz@unab.edu.co', 'Colombia', '2004-01-16'),
('UNABGibraltar', 'Mateo Esteban Silva', 'mesilva@unab.edu.co', 'Colombia', '2003-05-09'),
('NevadoHorizon', 'Daniela Patricia Ríos', 'dprios@ucaldas.edu.co', 'Colombia', '2003-10-21'),
('ManizalesCaustic', 'Sebastián Duque', 'sduque@ucaldas.edu.co', 'Colombia', '2002-08-15'),
('PereiraBloodhound', 'María Fernanda Vargas', 'mfvargas@utp.edu.co', 'Colombia', '2004-03-28'),
('UTPBangalore', 'Julián Andrés Mejía', 'jamejia@utp.edu.co', 'Colombia', '2003-07-02'),
('CesaLifeline', 'Isabella Torres', 'itorres@cesa.edu.co', 'Colombia', '2004-09-11'),
('ChicoOctane', 'Nicolás Mendoza', 'nmendoza@cesa.edu.co', 'Colombia', '2003-11-25');

-- ============================================================================
-- 5. EQUIPO - JUGADOR 
-- ============================================================================
INSERT INTO equipo_jugador (equipo_id, jugador_id, rol_juego, es_titular, fecha_ingreso, estado) VALUES
-- Marvel Rivals (Equipos 1..4 -> Jugadores 1..24)
(1, 1, 'Duelist', TRUE, '2025-01-15', 'ACTIVO'), (1, 2, 'Duelist', TRUE, '2025-01-15', 'ACTIVO'),
(1, 3, 'Vanguard', TRUE, '2025-02-01', 'ACTIVO'), (1, 4, 'Strategist', TRUE, '2025-02-01', 'ACTIVO'),
(1, 5, 'Vanguard', TRUE, '2025-03-10', 'ACTIVO'), (1, 6, 'Strategist', TRUE, '2025-03-10', 'ACTIVO'),
(2, 7, 'Vanguard', TRUE, '2025-01-20', 'ACTIVO'), (2, 8, 'Duelist', TRUE, '2025-01-20', 'ACTIVO'),
(2, 9, 'Duelist', TRUE, '2025-02-04', 'ACTIVO'), (2, 10, 'Vanguard', TRUE, '2025-02-04', 'ACTIVO'),
(2, 11, 'Strategist', TRUE, '2025-02-15', 'ACTIVO'), (2, 12, 'Strategist', TRUE, '2025-02-15', 'ACTIVO'),
(3, 13, 'Strategist', TRUE, '2025-02-05', 'ACTIVO'), (3, 14, 'Duelist', TRUE, '2025-02-05', 'ACTIVO'),
(3, 15, 'Strategist', TRUE, '2025-02-06', 'ACTIVO'), (3, 16, 'Duelist', TRUE, '2025-02-10', 'ACTIVO'),
(3, 17, 'Vanguard', TRUE, '2025-02-10', 'ACTIVO'), (3, 18, 'Vanguard', TRUE, '2025-02-12', 'ACTIVO'),
(4, 19, 'Duelist', TRUE, '2025-02-12', 'ACTIVO'), (4, 20, 'Duelist', TRUE, '2025-02-12', 'ACTIVO'),
(4, 21, 'Strategist', TRUE, '2025-02-13', 'ACTIVO'), (4, 22, 'Vanguard', TRUE, '2025-02-14', 'ACTIVO'),
(4, 23, 'Strategist', TRUE, '2025-02-14', 'ACTIVO'), (4, 24, 'Vanguard', TRUE, '2025-02-15', 'ACTIVO'),

-- LoL (Equipos 5..8 -> Jugadores 25..36)
(5, 25, 'Top Laner', TRUE, '2025-01-18', 'ACTIVO'), (5, 26, 'Mid Laner', TRUE, '2025-01-18', 'ACTIVO'), (5, 27, 'Support', TRUE, '2025-01-19', 'ACTIVO'),
(6, 28, 'Jungler', TRUE, '2025-02-05', 'ACTIVO'), (6, 29, 'Mid Laner', TRUE, '2025-02-05', 'ACTIVO'), (6, 30, 'Support', TRUE, '2025-02-06', 'ACTIVO'),
(7, 31, 'Top Laner', TRUE, '2025-01-30', 'ACTIVO'), (7, 32, 'Mid Laner', TRUE, '2025-01-30', 'ACTIVO'), (7, 33, 'AD Carry', TRUE, '2025-01-31', 'ACTIVO'),
(8, 34, 'Top Laner', TRUE, '2025-01-10', 'ACTIVO'), (8, 35, 'Jungler', TRUE, '2025-01-10', 'ACTIVO'), (8, 36, 'Support', TRUE, '2025-01-11', 'ACTIVO'),

-- Valorant (Equipos 9..12 -> Jugadores 37..48)
(9, 37, 'Duelist', TRUE, '2025-02-10', 'ACTIVO'), (9, 38, 'Controller', TRUE, '2025-02-10', 'ACTIVO'), (9, 39, 'Initiator', TRUE, '2025-02-11', 'ACTIVO'),
(10, 40, 'Duelist', TRUE, '2025-02-18', 'ACTIVO'), (10, 41, 'Duelist', TRUE, '2025-02-18', 'ACTIVO'), (10, 42, 'Sentinel', TRUE, '2025-02-19', 'ACTIVO'),
(11, 43, 'Initiator', TRUE, '2025-01-12', 'ACTIVO'), (11, 44, 'Duelist', TRUE, '2025-01-12', 'ACTIVO'), (11, 45, 'Controller', TRUE, '2025-01-13', 'ACTIVO'),
(12, 46, 'Sentinel', TRUE, '2025-03-01', 'ACTIVO'), (12, 47, 'Duelist', TRUE, '2025-03-01', 'ACTIVO'), (12, 48, 'Sentinel', TRUE, '2025-03-02', 'ACTIVO'),

-- CS2 (Equipos 13..16 -> Jugadores 49..60)
(13, 49, 'AWPer', TRUE, '2025-02-12', 'ACTIVO'), (13, 50, 'Entry Fragger', TRUE, '2025-02-12', 'ACTIVO'), (13, 51, 'IGL', TRUE, '2025-02-13', 'ACTIVO'),
(14, 52, 'AWPer', TRUE, '2025-01-30', 'ACTIVO'), (14, 53, 'Rifler', TRUE, '2025-01-30', 'ACTIVO'), (14, 54, 'Lurker', TRUE, '2025-01-31', 'ACTIVO'),
(15, 55, 'Rifler', TRUE, '2025-03-02', 'ACTIVO'), (15, 56, 'Entry Fragger', TRUE, '2025-03-02', 'ACTIVO'), (15, 57, 'Support', TRUE, '2025-03-03', 'ACTIVO'),
(16, 58, 'IGL', TRUE, '2025-02-20', 'ACTIVO'), (16, 59, 'AWPer', TRUE, '2025-02-20', 'ACTIVO'), (16, 60, 'Support', TRUE, '2025-02-21', 'ACTIVO'),

-- Rocket League (Equipos 17..20 -> Jugadores 61..72)
(17, 61, 'Striker', TRUE, '2025-01-10', 'ACTIVO'), (17, 62, 'Midfielder', TRUE, '2025-01-10', 'ACTIVO'), (17, 63, 'Goalkeeper', TRUE, '2025-01-11', 'ACTIVO'),
(18, 64, 'Midfielder', TRUE, '2025-01-12', 'ACTIVO'), (18, 65, 'Striker', TRUE, '2025-01-12', 'ACTIVO'), (18, 66, 'Goalkeeper', TRUE, '2025-01-13', 'ACTIVO'),
(19, 67, 'Striker', TRUE, '2025-01-15', 'ACTIVO'), (19, 68, 'Midfielder', TRUE, '2025-01-15', 'ACTIVO'), (19, 69, 'Goalkeeper', TRUE, '2025-01-16', 'ACTIVO'),
(20, 70, 'Striker', TRUE, '2025-01-20', 'ACTIVO'), (20, 71, 'Midfielder', TRUE, '2025-01-20', 'ACTIVO'), (20, 72, 'Goalkeeper', TRUE, '2025-01-21', 'ACTIVO'),

-- Overwatch 2 (Equipos 21..24 -> Jugadores 73..84)
(21, 73, 'Damage', TRUE, '2025-03-01', 'ACTIVO'), (21, 74, 'Tank', TRUE, '2025-03-01', 'ACTIVO'), (21, 75, 'Support', TRUE, '2025-03-02', 'ACTIVO'),
(22, 76, 'Damage', TRUE, '2025-03-02', 'ACTIVO'), (22, 77, 'Tank', TRUE, '2025-03-02', 'ACTIVO'), (22, 78, 'Support', TRUE, '2025-03-03', 'ACTIVO'),
(23, 79, 'Damage', TRUE, '2025-02-21', 'ACTIVO'), (23, 80, 'Damage', TRUE, '2025-02-21', 'ACTIVO'), (23, 81, 'Support', TRUE, '2025-02-22', 'ACTIVO'),
(24, 82, 'Damage', TRUE, '2025-01-25', 'ACTIVO'), (24, 83, 'Tank', TRUE, '2025-01-25', 'ACTIVO'), (24, 84, 'Support', TRUE, '2025-01-26', 'ACTIVO'),

-- Dota 2 (Equipos 25..28 -> Jugadores 85..96)
(25, 85, 'Carry', TRUE, '2025-02-20', 'ACTIVO'), (25, 86, 'Midlaner', TRUE, '2025-02-20', 'ACTIVO'), (25, 87, 'Hard Support', TRUE, '2025-02-21', 'ACTIVO'),
(26, 88, 'Offlaner', TRUE, '2025-02-21', 'ACTIVO'), (26, 89, 'Midlaner', TRUE, '2025-02-21', 'ACTIVO'), (26, 90, 'Soft Support', TRUE, '2025-02-22', 'ACTIVO'),
(27, 91, 'Carry', TRUE, '2025-01-18', 'ACTIVO'), (27, 92, 'Midlaner', TRUE, '2025-01-18', 'ACTIVO'), (27, 93, 'Hard Support', TRUE, '2025-01-19', 'ACTIVO'),
(28, 94, 'Offlaner', TRUE, '2025-01-30', 'ACTIVO'), (28, 95, 'Soft Support', TRUE, '2025-01-30', 'ACTIVO'), (28, 96, 'Carry', TRUE, '2025-01-31', 'ACTIVO'),

-- Rainbow Six Siege (Equipos 29..32 -> Jugadores 97..100 y 109..116)
(29, 97, 'Entry Fragger', TRUE, '2025-01-25', 'ACTIVO'), (29, 109, 'Hard Breacher', TRUE, '2025-01-26', 'ACTIVO'), (29, 110, 'Intel', TRUE, '2025-01-26', 'ACTIVO'),
(30, 98, 'Anchor', TRUE, '2025-01-28', 'ACTIVO'),        (30, 111, 'Roamer', TRUE, '2025-01-29', 'ACTIVO'),        (30, 112, 'Hard Breacher', TRUE, '2025-01-29', 'ACTIVO'),
(31, 99, 'Support', TRUE, '2025-02-10', 'ACTIVO'),       (31, 113, 'Roamer', TRUE, '2025-02-11', 'ACTIVO'),        (31, 114, 'Entry Fragger', TRUE, '2025-02-11', 'ACTIVO'),
(32, 100, 'Hard Breacher', TRUE, '2025-02-18', 'ACTIVO'),(32, 115, 'Anchor', TRUE, '2025-02-19', 'ACTIVO'),        (32, 116, 'Support', TRUE, '2025-02-19', 'ACTIVO'),

-- Apex Legends (Equipos 33..36 -> Jugadores 101..104 y 117..124)
(33, 101, 'Fragger', TRUE, '2025-03-05', 'ACTIVO'),      (33, 117, 'Movement', TRUE, '2025-03-06', 'ACTIVO'),      (33, 118, 'Support', TRUE, '2025-03-06', 'ACTIVO'),
(34, 102, 'Recon', TRUE, '2025-03-06', 'ACTIVO'),        (34, 119, 'Movement', TRUE, '2025-03-07', 'ACTIVO'),      (34, 120, 'Controller', TRUE, '2025-03-07', 'ACTIVO'),
(35, 103, 'Movement', TRUE, '2025-02-14', 'ACTIVO'),     (35, 121, 'Recon', TRUE, '2025-02-15', 'ACTIVO'),         (35, 122, 'Fragger', TRUE, '2025-02-15', 'ACTIVO'),
(36, 104, 'Support', TRUE, '2025-02-15', 'ACTIVO'),      (36, 123, 'Recon', TRUE, '2025-02-16', 'ACTIVO'),         (36, 124, 'Movement', TRUE, '2025-02-16', 'ACTIVO'),

-- EA Sports FC 26 (Equipos 37..40 -> Jugadores 105..108, 1v1 individual)
(37, 105, 'Player 1', TRUE, '2025-02-14', 'ACTIVO'),
(38, 106, 'Player 1', TRUE, '2025-02-15', 'ACTIVO'),
(39, 107, 'Player 1', TRUE, '2025-01-15', 'ACTIVO'),
(40, 108, 'Player 1', TRUE, '2025-02-05', 'ACTIVO');

-- ============================================================================
-- 6. INSCRIPCIONES (40: los 4 equipos de cada torneo; 6 pts campeón, 3 pts subcampeón)
-- ============================================================================
INSERT INTO inscripcion (torneo_id, equipo_id, fecha_pago, monto_pagado, estado_pago, puntos_acumulados) VALUES
-- Torneo 1: Marvel Rivals
(1, 1, '2026-08-20 14:30:00', 150000.00, 'PAGADO', 6),
(1, 2, '2026-08-21 10:15:00', 150000.00, 'PAGADO', 0),
(1, 3, '2026-08-21 16:40:00', 150000.00, 'PAGADO', 3),
(1, 4, '2026-08-22 09:00:00', 150000.00, 'PAGADO', 0),
-- Torneo 2: LoL
(2, 5, '2026-08-10 12:00:00', 200000.00, 'PAGADO', 6),
(2, 6, '2026-08-11 17:30:00', 200000.00, 'PAGADO', 0),
(2, 7, '2026-08-12 09:15:00', 200000.00, 'PAGADO', 3),
(2, 8, '2026-08-12 14:20:00', 200000.00, 'PAGADO', 0),
-- Torneo 3: Valorant
(3, 9, '2026-09-01 08:45:00', 120000.00, 'PAGADO', 6),
(3, 10, '2026-09-02 09:20:00', 120000.00, 'PAGADO', 0),
(3, 11, '2026-09-02 11:00:00', 120000.00, 'PAGADO', 3),
(3, 12, '2026-09-03 16:10:00', 120000.00, 'PAGADO', 0),
-- Torneo 4: CS2
(4, 13, '2026-09-20 11:00:00', 140000.00, 'PAGADO', 6),
(4, 14, '2026-09-21 15:10:00', 140000.00, 'PAGADO', 0),
(4, 15, '2026-09-22 10:00:00', 140000.00, 'PAGADO', 3),
(4, 16, '2026-09-22 14:30:00', 140000.00, 'PAGADO', 0),
-- Torneo 5: Rocket League
(5, 17, '2026-06-25 10:00:00', 80000.00, 'PAGADO', 3),
(5, 18, '2026-06-26 11:30:00', 80000.00, 'PAGADO', 0),
(5, 19, '2026-06-26 15:00:00', 80000.00, 'PAGADO', 6),
(5, 20, '2026-06-27 09:45:00', 80000.00, 'PAGADO', 0),
-- Torneo 6: Overwatch 2
(6, 21, '2026-05-20 14:00:00', 100000.00, 'PAGADO', 6),
(6, 22, '2026-05-21 16:00:00', 100000.00, 'PAGADO', 0),
(6, 23, '2026-05-22 10:30:00', 100000.00, 'PAGADO', 3),
(6, 24, '2026-05-22 13:15:00', 100000.00, 'PAGADO', 0),
-- Torneo 7: Dota 2
(7, 25, '2026-10-01 09:00:00', 130000.00, 'PAGADO', 3),
(7, 26, '2026-10-02 10:30:00', 130000.00, 'PAGADO', 0),
(7, 27, '2026-10-03 12:00:00', 130000.00, 'PAGADO', 6),
(7, 28, '2026-10-03 16:40:00', 130000.00, 'PAGADO', 0),
-- Torneo 8: Rainbow Six Siege
(8, 29, '2026-08-12 13:15:00', 110000.00, 'PAGADO', 6),
(8, 30, '2026-08-13 14:45:00', 110000.00, 'PAGADO', 0),
(8, 31, '2026-08-14 09:20:00', 110000.00, 'PAGADO', 3),
(8, 32, '2026-08-14 15:50:00', 110000.00, 'PAGADO', 0),
-- Torneo 9: Apex Legends
(9, 33, '2026-10-20 12:00:00', 95000.00, 'PAGADO', 6),
(9, 34, '2026-10-21 15:20:00', 95000.00, 'PAGADO', 0),
(9, 35, '2026-10-22 10:10:00', 95000.00, 'PAGADO', 3),
(9, 36, '2026-10-22 14:00:00', 95000.00, 'PAGADO', 0),
-- Torneo 10: EA Sports FC 26
(10, 37, '2026-09-05 10:10:00', 70000.00, 'PAGADO', 3),
(10, 38, '2026-09-06 11:40:00', 70000.00, 'PAGADO', 0),
(10, 39, '2026-09-06 15:30:00', 70000.00, 'PAGADO', 6),
(10, 40, '2026-09-07 09:50:00', 70000.00, 'PAGADO', 0);

-- ============================================================================
-- 7. PARTIDAS (30: 3 partidas por torneo -> Semifinal 1, Semifinal 2 y Final)
-- ============================================================================
INSERT INTO partida (torneo_id, equipo_local_id, equipo_visitante_id, fecha_hora, fase, puntaje_local, puntaje_visitante, ganador_id, estado) VALUES
-- Torneo 1: Marvel Rivals (Partidas 1..3)
(1, 1, 2, '2026-09-10 18:00:00', 'Semifinal 1', 2, 0, 1, 'FINALIZADA'),
(1, 3, 4, '2026-09-10 20:00:00', 'Semifinal 2', 2, 1, 3, 'FINALIZADA'),
(1, 1, 3, '2026-09-20 19:00:00', 'Final',       2, 1, 1, 'FINALIZADA'),

-- Torneo 2: LoL (Partidas 4..6)
(2, 5, 6, '2026-09-12 18:00:00', 'Semifinal 1', 2, 1, 5, 'FINALIZADA'),
(2, 7, 8, '2026-09-12 20:30:00', 'Semifinal 2', 2, 0, 7, 'FINALIZADA'),
(2, 5, 7, '2026-09-25 19:00:00', 'Final',       2, 0, 5, 'FINALIZADA'),

-- Torneo 3: Valorant (Partidas 7..9)
(3, 9,  10, '2026-09-18 18:00:00', 'Semifinal 1', 13, 9,  9,  'FINALIZADA'),
(3, 11, 12, '2026-09-18 20:00:00', 'Semifinal 2', 13, 11, 11, 'FINALIZADA'),
(3, 9,  11, '2026-09-28 19:00:00', 'Final',       13, 8,  9,  'FINALIZADA'),

-- Torneo 4: CS2 (Partidas 10..12)
(4, 13, 14, '2026-10-08 18:00:00', 'Semifinal 1', 13, 10, 13, 'FINALIZADA'),
(4, 15, 16, '2026-10-08 20:00:00', 'Semifinal 2', 13, 7,  15, 'FINALIZADA'),
(4, 13, 15, '2026-10-18 19:00:00', 'Final',       13, 11, 13, 'FINALIZADA'),

-- Torneo 5: Rocket League (Partidas 13..15)
(5, 17, 18, '2026-07-15 17:00:00', 'Semifinal 1', 3, 1, 17, 'FINALIZADA'),
(5, 19, 20, '2026-07-15 18:30:00', 'Semifinal 2', 3, 0, 19, 'FINALIZADA'),
(5, 19, 17, '2026-07-28 18:00:00', 'Final',       3, 2, 19, 'FINALIZADA'),

-- Torneo 6: Overwatch 2 (Partidas 16..18)
(6, 21, 22, '2026-06-14 18:00:00', 'Semifinal 1', 2, 0, 21, 'FINALIZADA'),
(6, 23, 24, '2026-06-14 20:00:00', 'Semifinal 2', 2, 1, 23, 'FINALIZADA'),
(6, 21, 23, '2026-06-27 19:00:00', 'Final',       2, 1, 21, 'FINALIZADA'),

-- Torneo 7: Dota 2 (Partidas 19..21)
(7, 25, 26, '2026-10-20 18:00:00', 'Semifinal 1', 2, 1, 25, 'FINALIZADA'),
(7, 27, 28, '2026-10-20 20:30:00', 'Semifinal 2', 2, 0, 27, 'FINALIZADA'),
(7, 27, 25, '2026-11-02 19:00:00', 'Final',       2, 0, 27, 'FINALIZADA'),

-- Torneo 8: Rainbow Six Siege (Partidas 22..24)
(8, 29, 30, '2026-09-05 18:00:00', 'Semifinal 1', 7, 5, 29, 'FINALIZADA'),
(8, 31, 32, '2026-09-05 20:00:00', 'Semifinal 2', 7, 4, 31, 'FINALIZADA'),
(8, 29, 31, '2026-09-24 19:00:00', 'Final',       7, 6, 29, 'FINALIZADA'),

-- Torneo 9: Apex Legends (Partidas 25..27)
(9, 33, 34, '2026-11-05 18:00:00', 'Semifinal 1', 18, 12, 33, 'FINALIZADA'),
(9, 35, 36, '2026-11-05 20:00:00', 'Semifinal 2', 16, 11, 35, 'FINALIZADA'),
(9, 33, 35, '2026-11-18 19:00:00', 'Final',       21, 15, 33, 'FINALIZADA'),

-- Torneo 10: EA Sports FC 26 (Partidas 28..30)
(10, 37, 38, '2026-09-20 16:00:00', 'Semifinal 1', 4, 2, 37, 'FINALIZADA'),
(10, 39, 40, '2026-09-20 17:30:00', 'Semifinal 2', 3, 1, 39, 'FINALIZADA'),
(10, 39, 37, '2026-10-04 17:00:00', 'Final',       2, 1, 39, 'FINALIZADA');

-- ============================================================================
-- 8. ESTADÍSTICAS DE PARTIDA 
-- ============================================================================
INSERT INTO estadistica_partida (partida_id, jugador_id, kills, deaths, assists, mvp) VALUES
-- TORNEO 1: MARVEL RIVALS
-- Partida 1 (Semifinal 1: Noctua Owls [1..6] vs Cerberos [7..12])
(1, 1, 27, 5, 9, TRUE),  (1, 2, 23, 6, 11, FALSE), (1, 3, 16, 4, 14, FALSE),
(1, 4, 6, 3, 31, FALSE),  (1, 5, 14, 5, 18, FALSE), (1, 6, 8, 4, 28, FALSE),
(1, 7, 15, 19, 7, FALSE), (1, 8, 18, 17, 6, FALSE), (1, 9, 14, 16, 8, FALSE),
(1, 10, 11, 15, 12, FALSE),(1, 11, 5, 14, 22, FALSE),(1, 12, 4, 13, 20, FALSE),
-- Partida 2 (Semifinal 2: Lobo Esports [13..18] vs EAFIT Titans [19..24])
(2, 13, 24, 7, 12, TRUE), (2, 14, 21, 8, 10, FALSE), (2, 15, 7, 5, 29, FALSE),
(2, 16, 19, 9, 11, FALSE),(2, 17, 13, 6, 17, FALSE), (2, 18, 11, 7, 19, FALSE),
(2, 19, 20, 16, 8, FALSE),(2, 20, 17, 15, 9, FALSE), (2, 21, 6, 14, 24, FALSE),
(2, 22, 12, 17, 11, FALSE),(2, 23, 5, 13, 21, FALSE),(2, 24, 10, 16, 13, FALSE),
-- Partida 3 (FINAL Marvel Rivals: Noctua Owls [1..6] vs Lobo Esports [13..18])
(3, 1, 31, 6, 11, FALSE), (3, 2, 29, 7, 13, TRUE),  (3, 3, 18, 5, 16, FALSE),
(3, 4, 8, 4, 35, FALSE),  (3, 5, 15, 6, 20, FALSE), (3, 6, 9, 5, 32, FALSE),
(3, 13, 22, 18, 10, FALSE),(3, 14, 20, 19, 8, FALSE),(3, 15, 6, 15, 26, FALSE),
(3, 16, 17, 18, 9, FALSE),(3, 17, 12, 17, 14, FALSE),(3, 18, 10, 16, 15, FALSE),

-- TORNEO 2: LEAGUE OF LEGENDS
-- Partida 4 (Semifinal 1: Noctua Owls LoL [25..27] vs Lobo Esports LoL [28..30])
(4, 25, 8, 2, 9, FALSE), (4, 26, 11, 3, 14, TRUE), (4, 27, 2, 4, 21, FALSE),
(4, 28, 6, 8, 9, FALSE), (4, 29, 7, 7, 5, FALSE),  (4, 30, 1, 6, 12, FALSE),
-- Partida 5 (Semifinal 2: UdeA Cóndores LoL [31..33] vs Sabana Knights LoL [34..36])
(5, 31, 7, 1, 10, FALSE),(5, 32, 9, 2, 11, FALSE), (5, 33, 12, 2, 8, TRUE),
(5, 34, 3, 9, 4, FALSE), (5, 35, 4, 8, 5, FALSE),  (5, 36, 1, 11, 7, FALSE),
-- Partida 6 (FINAL LoL: Noctua Owls LoL [25..27] vs UdeA Cóndores LoL [31..33])
(6, 25, 9, 1, 12, TRUE), (6, 26, 10, 2, 13, FALSE),(6, 27, 3, 2, 24, FALSE),
(6, 31, 4, 7, 5, FALSE), (6, 32, 5, 8, 4, FALSE),  (6, 33, 6, 7, 3, FALSE),

-- TORNEO 3: VALORANT
-- Partida 7 (Semifinal 1: Rosario Eagles [37..39] vs Univalle Dragons [40..42])
(7, 37, 24, 14, 6, TRUE), (7, 38, 15, 13, 11, FALSE),(7, 39, 18, 15, 14, FALSE),
(7, 40, 16, 18, 8, FALSE),(7, 41, 19, 19, 4, FALSE), (7, 42, 12, 16, 10, FALSE),
-- Partida 8 (Semifinal 2: Externado Phoenix [43..45] vs Uninorte Sharks [46..48])
(8, 43, 21, 15, 9, FALSE),(8, 44, 25, 16, 5, TRUE),  (8, 45, 14, 14, 13, FALSE),
(8, 46, 17, 19, 7, FALSE),(8, 47, 20, 20, 4, FALSE), (8, 48, 13, 21, 9, FALSE),
-- Partida 9 (FINAL Valorant: Rosario Eagles [37..39] vs Externado Phoenix [43..45])
(9, 37, 26, 12, 7, TRUE), (9, 38, 17, 11, 12, FALSE),(9, 39, 19, 13, 15, FALSE),
(9, 43, 15, 20, 8, FALSE),(9, 44, 18, 21, 4, FALSE), (9, 45, 11, 21, 10, FALSE),

-- TORNEO 4: COUNTER-STRIKE 2
-- Partida 10 (Semifinal 1: EAFIT Titans [49..51] vs UdeA Cóndores [52..54])
(10, 49, 26, 15, 5, TRUE), (10, 50, 18, 17, 9, FALSE),(10, 51, 21, 16, 6, FALSE),
(10, 52, 19, 20, 7, FALSE),(10, 53, 17, 19, 5, FALSE),(10, 54, 14, 18, 11, FALSE),
-- Partida 11 (Semifinal 2: UIS Bucaros [55..57] vs Distrital Hackers [58..60])
(11, 55, 22, 12, 6, FALSE),(11, 56, 25, 13, 4, TRUE), (11, 57, 16, 11, 10, FALSE),
(11, 58, 14, 21, 8, FALSE),(11, 59, 15, 20, 5, FALSE),(11, 60, 11, 22, 7, FALSE),
-- Partida 12 (FINAL CS2: EAFIT Titans [49..51] vs UIS Bucaros [55..57])
(12, 49, 28, 16, 4, TRUE), (12, 50, 20, 18, 7, FALSE),(12, 51, 19, 17, 9, FALSE),
(12, 55, 18, 22, 6, FALSE),(12, 56, 21, 23, 3, FALSE),(12, 57, 14, 22, 8, FALSE),

-- TORNEO 5: ROCKET LEAGUE
-- Partida 13 (Semifinal 1: Sabana Knights [61..63] vs Externado Phoenix [64..66])
(13, 61, 5, 1, 3, TRUE), (13, 62, 2, 2, 4, FALSE), (13, 63, 1, 0, 2, FALSE),
(13, 64, 1, 4, 1, FALSE),(13, 65, 2, 3, 1, FALSE), (13, 66, 0, 2, 2, FALSE),
-- Partida 14 (Semifinal 2: Noctua Owls RL [67..69] vs Cerberos RL [70..72])
(14, 67, 6, 0, 2, TRUE), (14, 68, 3, 1, 4, FALSE), (14, 69, 1, 0, 3, FALSE),
(14, 70, 1, 5, 0, FALSE),(14, 71, 0, 3, 1, FALSE), (14, 72, 0, 2, 1, FALSE),
-- Partida 15 (FINAL Rocket League: Noctua Owls RL [67..69] vs Sabana Knights [61..63])
(15, 67, 4, 2, 3, TRUE), (15, 68, 3, 1, 2, FALSE), (15, 69, 2, 1, 4, FALSE),
(15, 61, 3, 4, 1, FALSE),(15, 62, 2, 3, 2, FALSE), (15, 63, 1, 2, 1, FALSE),

-- TORNEO 6: OVERWATCH 2
-- Partida 16 (Semifinal 1: Uninorte Sharks [73..75] vs UIS Bucaros [76..78])
(16, 73, 22, 6, 10, TRUE), (16, 74, 15, 5, 14, FALSE),(16, 75, 4, 3, 26, FALSE),
(16, 76, 12, 15, 6, FALSE),(16, 77, 9, 14, 9, FALSE), (16, 78, 3, 12, 18, FALSE),
-- Partida 17 (Semifinal 2: UPB Guardians [79..81] vs ICESI Wolves [82..84])
(17, 79, 20, 8, 9, TRUE),  (17, 80, 18, 9, 7, FALSE), (17, 81, 5, 4, 24, FALSE),
(17, 82, 15, 14, 6, FALSE),(17, 83, 11, 15, 8, FALSE),(17, 84, 4, 14, 19, FALSE),
-- Partida 18 (FINAL Overwatch 2: Uninorte Sharks [73..75] vs UPB Guardians [79..81])
(18, 73, 25, 7, 11, TRUE), (18, 74, 17, 6, 15, FALSE),(18, 75, 6, 4, 29, FALSE),
(18, 79, 16, 16, 7, FALSE),(18, 80, 14, 17, 6, FALSE),(18, 81, 4, 15, 21, FALSE),

-- TORNEO 7: DOTA 2
-- Partida 19 (Semifinal 1: Distrital Hackers [85..87] vs UPB Ancient [88..90])
(19, 85, 14, 4, 12, TRUE), (19, 86, 11, 5, 15, FALSE),(19, 87, 3, 6, 22, FALSE),
(19, 88, 7, 11, 13, FALSE),(19, 89, 9, 10, 8, FALSE), (19, 90, 2, 9, 15, FALSE),
-- Partida 20 (Semifinal 2: Noctua Owls Dota [91..93] vs UdeA Cóndores [94..96])
(20, 91, 16, 2, 11, TRUE), (20, 92, 12, 3, 14, FALSE),(20, 93, 4, 3, 25, FALSE),
(20, 94, 5, 11, 6, FALSE), (20, 95, 3, 12, 8, FALSE), (20, 96, 6, 9, 4, FALSE),
-- Partida 21 (FINAL Dota 2: Noctua Owls Dota [91..93] vs Distrital Hackers [85..87])
(21, 91, 15, 3, 13, TRUE), (21, 92, 13, 2, 16, FALSE),(21, 93, 3, 4, 27, FALSE),
(21, 85, 8, 10, 7, FALSE), (21, 86, 7, 11, 6, FALSE), (21, 87, 2, 10, 14, FALSE),

-- TORNEO 8: RAINBOW SIX SIEGE
-- Partida 22 (Semifinal 1: ICESI Wolves [97,109,110] vs Utadeo Krakens [98,111,112])
(22, 97, 13, 7, 4, TRUE),  (22, 109, 10, 8, 5, FALSE), (22, 110, 7, 6, 8, FALSE),
(22, 98, 9, 10, 5, FALSE), (22, 111, 8, 9, 4, FALSE),  (22, 112, 6, 10, 6, FALSE),
-- Partida 23 (Semifinal 2: Rosario Tactical [99,113,114] vs Univalle Breach [100,115,116])
(23, 99, 12, 6, 5, TRUE),  (23, 113, 11, 7, 4, FALSE), (23, 114, 9, 8, 6, FALSE),
(23, 100, 8, 9, 4, FALSE), (23, 115, 7, 10, 5, FALSE), (23, 116, 5, 9, 7, FALSE),
-- Partida 24 (FINAL R6: ICESI Wolves [97,109,110] vs Rosario Tactical [99,113,114])
(24, 97, 14, 8, 5, TRUE),  (24, 109, 12, 9, 6, FALSE), (24, 110, 8, 7, 9, FALSE),
(24, 99, 11, 10, 4, FALSE),(24, 113, 10, 11, 3, FALSE),(24, 114, 9, 10, 5, FALSE),

-- TORNEO 9: APEX LEGENDS
-- Partida 25 (Semifinal 1: UNAB Leopards [101,117,118] vs Caldas Volcanos [102,119,120])
(25, 101, 9, 2, 5, TRUE),  (25, 117, 6, 3, 7, FALSE),  (25, 118, 3, 2, 9, FALSE),
(25, 102, 4, 5, 6, FALSE), (25, 119, 5, 6, 4, FALSE),  (25, 120, 3, 5, 6, FALSE),
-- Partida 26 (Semifinal 2: UTP Risaralda [103,121,122] vs Cesa Lions Apex [104,123,124])
(26, 103, 8, 3, 4, TRUE),  (26, 121, 5, 3, 6, FALSE),  (26, 122, 3, 2, 7, FALSE),
(26, 104, 5, 6, 3, FALSE), (26, 123, 3, 5, 5, FALSE),  (26, 124, 3, 6, 3, FALSE),
-- Partida 27 (FINAL Apex: UNAB Leopards [101,117,118] vs UTP Risaralda [103,121,122])
(27, 101, 11, 2, 6, TRUE), (27, 117, 7, 3, 8, FALSE),  (27, 118, 3, 1, 10, FALSE),
(27, 103, 7, 5, 4, FALSE), (27, 121, 5, 6, 5, FALSE),  (27, 122, 3, 5, 6, FALSE),

-- TORNEO 10: EA SPORTS FC 26 (1v1 individual)
-- Partida 28 (Semifinal 1: Tecnológica Pereira FC [105] vs Cesa Lions FC [106])
(28, 105, 4, 2, 2, TRUE),  (28, 106, 2, 4, 1, FALSE),
-- Partida 29 (Semifinal 2: Noctua Owls FC [107] vs Javeriana Strikers [108])
(29, 107, 3, 1, 2, TRUE),  (29, 108, 1, 3, 1, FALSE),
-- Partida 30 (FINAL EA FC 26: Noctua Owls FC [107] vs Tecnológica Pereira FC [105])
(30, 107, 2, 1, 1, TRUE),  (30, 105, 1, 2, 1, FALSE);