SET NAMES utf8mb4;
USE esports_torneos;

DROP VIEW IF EXISTS vw_tabla_posiciones;
DROP VIEW IF EXISTS vw_ranking_jugadores;
DROP VIEW IF EXISTS vw_cuadro_torneos;

DROP FUNCTION IF EXISTS fn_calcular_kda;
DROP FUNCTION IF EXISTS fn_edad_jugador;

DROP TRIGGER IF EXISTS trg_validar_cupo_equipo;
DROP TRIGGER IF EXISTS trg_actualizar_puntos_partida;
DROP TRIGGER IF EXISTS trg_validar_cupo_equipo_upd;

DROP PROCEDURE IF EXISTS sp_inscribir_equipo_torneo;
DROP PROCEDURE IF EXISTS sp_programar_partida;
DROP PROCEDURE IF EXISTS sp_registrar_resultado_partida;

-- ============================================================================
-- 1. FUNCIONES 
-- ============================================================================
DELIMITER //

-- Función 1: Calcula el índice KDA con deaths = 0
CREATE FUNCTION fn_calcular_kda(
    p_kills INT,
    p_deaths INT,
    p_assists INT
)
RETURNS DECIMAL(6, 2)
DETERMINISTIC
NO SQL
BEGIN
    IF p_deaths IS NULL OR p_deaths <= 0 THEN
        RETURN CAST((IFNULL(p_kills, 0) + IFNULL(p_assists, 0)) AS DECIMAL(6, 2));
    END IF;
    RETURN ROUND((IFNULL(p_kills, 0) + IFNULL(p_assists, 0)) / p_deaths, 2);
END //

-- Función 2: Calcula la edad actual del jugador en años cumplidos
CREATE FUNCTION fn_edad_jugador(
    p_fecha_nacimiento DATE
)
RETURNS INT
NOT DETERMINISTIC
NO SQL
BEGIN
    RETURN TIMESTAMPDIFF(YEAR, p_fecha_nacimiento, CURDATE());
END //

DELIMITER ;

-- ============================================================================
-- 2. VISTAS
-- ============================================================================

-- Vista 1: Tabla de posiciones y balance por torneo y equipo
CREATE VIEW vw_tabla_posiciones AS
SELECT
    t.torneo_id,
    t.nombre AS torneo,
    v.nombre AS videojuego,
    e.equipo_id,
    e.nombre AS equipo,
    e.tag,
    e.universidad,
    i.estado_pago,
    i.puntos_acumulados,
    COUNT(p.partida_id) AS partidas_jugadas,
    SUM(CASE WHEN p.ganador_id = e.equipo_id THEN 1 ELSE 0 END) AS victorias,
    SUM(CASE WHEN p.ganador_id IS NOT NULL AND p.ganador_id <> e.equipo_id THEN 1 ELSE 0 END) AS derrotas
FROM inscripcion i
INNER JOIN torneo t      ON i.torneo_id = t.torneo_id
INNER JOIN videojuego v  ON t.juego_id = v.juego_id
INNER JOIN equipo e      ON i.equipo_id = e.equipo_id
LEFT JOIN partida p      ON p.torneo_id = t.torneo_id
                         AND p.estado = 'FINALIZADA'
                         AND (p.equipo_local_id = e.equipo_id OR p.equipo_visitante_id = e.equipo_id)
GROUP BY
    t.torneo_id, t.nombre, v.nombre,
    e.equipo_id, e.nombre, e.tag, e.universidad,
    i.estado_pago, i.puntos_acumulados;

-- Vista 2: Ranking estadístico individual de jugadores universitarios
CREATE VIEW vw_ranking_jugadores AS
SELECT
    j.jugador_id,
    j.nickname,
    j.nombre_real,
    fn_edad_jugador(j.fecha_nacimiento) AS edad,
    e.nombre AS equipo,
    e.universidad,
    v.nombre AS videojuego,
    ej.rol_juego,
    COUNT(ep.estadistica_id) AS partidas_disputadas,
    IFNULL(SUM(ep.kills), 0) AS total_kills,
    IFNULL(SUM(ep.deaths), 0) AS total_deaths,
    IFNULL(SUM(ep.assists), 0) AS total_assists,
    fn_calcular_kda(SUM(ep.kills), SUM(ep.deaths), SUM(ep.assists)) AS kda_global,
    SUM(CASE WHEN ep.mvp = TRUE THEN 1 ELSE 0 END) AS premios_mvp
FROM jugador j
INNER JOIN equipo_jugador ej      ON j.jugador_id = ej.jugador_id
INNER JOIN equipo e               ON ej.equipo_id = e.equipo_id
INNER JOIN videojuego v           ON e.juego_id = v.juego_id
LEFT JOIN (estadistica_partida ep
           INNER JOIN partida p   ON p.partida_id = ep.partida_id)
       ON ep.jugador_id = j.jugador_id
      AND ej.equipo_id IN (p.equipo_local_id, p.equipo_visitante_id)
GROUP BY
    j.jugador_id, j.nickname, j.nombre_real, j.fecha_nacimiento,
    e.nombre, e.universidad, v.nombre, ej.rol_juego;

-- Vista 3: Cuadro completo de llaves y resultados por torneo
CREATE VIEW vw_cuadro_torneos AS
SELECT
    p.partida_id,
    t.torneo_id,
    t.nombre AS torneo,
    v.nombre AS videojuego,
    p.fase,
    p.fecha_hora,
    el.nombre AS equipo_local,
    el.universidad AS universidad_local,
    p.puntaje_local,
    ev.nombre AS equipo_visitante,
    ev.universidad AS universidad_visitante,
    p.puntaje_visitante,
    IFNULL(eg.nombre, 'Por definir') AS ganador,
    p.estado
FROM partida p
INNER JOIN torneo t      ON p.torneo_id = t.torneo_id
INNER JOIN videojuego v  ON t.juego_id = v.juego_id
INNER JOIN equipo el     ON p.equipo_local_id = el.equipo_id
INNER JOIN equipo ev     ON p.equipo_visitante_id = ev.equipo_id
LEFT JOIN equipo eg      ON p.ganador_id = eg.equipo_id;

-- ============================================================================
-- 3. TRIGGERS 
-- ============================================================================
DELIMITER //

-- Trigger 1: Impide exceder el límite de jugadores activos permitido por videojuego
-- (bloquea la fila del equipo para que dos fichajes simultáneos no lo superen)
CREATE TRIGGER trg_validar_cupo_equipo
BEFORE INSERT ON equipo_jugador
FOR EACH ROW
BEGIN
    DECLARE v_max_jugadores INT;
    DECLARE v_jugadores_actuales INT;

    IF NEW.estado = 'ACTIVO' THEN
        SELECT v.max_jugadores_equipo
        INTO v_max_jugadores
        FROM equipo e
        INNER JOIN videojuego v ON e.juego_id = v.juego_id
        WHERE e.equipo_id = NEW.equipo_id
        FOR UPDATE OF e;

        SELECT COUNT(*)
        INTO v_jugadores_actuales
        FROM equipo_jugador
        WHERE equipo_id = NEW.equipo_id
          AND estado = 'ACTIVO'
        FOR SHARE;

        IF v_jugadores_actuales >= v_max_jugadores THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Error de regla de negocio: El equipo ya alcanzó el cupo máximo de jugadores activos para este videojuego.';
        END IF;
    END IF;
END //

-- Trigger 2: Misma regla al reactivar un jugador (evita saltarse el cupo con UPDATE)
CREATE TRIGGER trg_validar_cupo_equipo_upd
BEFORE UPDATE ON equipo_jugador
FOR EACH ROW
BEGIN
    DECLARE v_max_jugadores INT;
    DECLARE v_jugadores_actuales INT;

    IF NEW.estado = 'ACTIVO' AND (OLD.estado <> 'ACTIVO' OR OLD.equipo_id <> NEW.equipo_id) THEN
        SELECT v.max_jugadores_equipo INTO v_max_jugadores
        FROM equipo e INNER JOIN videojuego v ON e.juego_id = v.juego_id
        WHERE e.equipo_id = NEW.equipo_id
        FOR UPDATE OF e;

        SELECT COUNT(*) INTO v_jugadores_actuales
        FROM equipo_jugador
        WHERE equipo_id = NEW.equipo_id AND estado = 'ACTIVO'
        FOR SHARE;

        IF v_jugadores_actuales >= v_max_jugadores THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Error de regla de negocio: El equipo ya alcanzó el cupo máximo de jugadores activos para este videojuego.';
        END IF;
    END IF;
END //

-- Trigger 3: Suma automáticamente 3 puntos al ganador cuando una partida pasa a FINALIZADA
CREATE TRIGGER trg_actualizar_puntos_partida
AFTER UPDATE ON partida
FOR EACH ROW
BEGIN
    IF OLD.estado <> 'FINALIZADA' AND NEW.estado = 'FINALIZADA' AND NEW.ganador_id IS NOT NULL THEN
        UPDATE inscripcion
        SET puntos_acumulados = puntos_acumulados + 3
        WHERE torneo_id = NEW.torneo_id
          AND equipo_id = NEW.ganador_id;
    END IF;
END //

DELIMITER ;

-- ============================================================================
-- 4. PROCEDIMIENTOS ALMACENADOS CON TRANSACCIONES (3)
-- ============================================================================
DELIMITER //

-- Procedimiento 1: Inscribir un equipo en un torneo validando juego, estado y plantilla
CREATE PROCEDURE sp_inscribir_equipo_torneo(
    IN p_torneo_id INT,
    IN p_equipo_id INT,
    IN p_monto_pagado DECIMAL(10, 2),
    IN p_estado_pago ENUM('PENDIENTE', 'PAGADO', 'EXENTO', 'RECHAZADO')
)
BEGIN
    DECLARE v_juego_torneo INT;
    DECLARE v_juego_equipo INT;
    DECLARE v_estado_torneo VARCHAR(20);
    DECLARE v_jugadores_activos INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT juego_id, estado
    INTO v_juego_torneo, v_estado_torneo
    FROM torneo
    WHERE torneo_id = p_torneo_id
    FOR UPDATE;

    IF v_juego_torneo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El torneo especificado no existe.';
    END IF;

    IF v_estado_torneo NOT IN ('PROGRAMADO', 'EN_CURSO') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se permiten inscripciones en torneos PROGRAMADOS o EN_CURSO.';
    END IF;

    SELECT juego_id
    INTO v_juego_equipo
    FROM equipo
    WHERE equipo_id = p_equipo_id;

    IF v_juego_equipo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El equipo especificado no existe.';
    END IF;

    IF v_juego_torneo <> v_juego_equipo THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El videojuego del equipo no coincide con el videojuego del torneo.';
    END IF;

    SELECT COUNT(*)
    INTO v_jugadores_activos
    FROM equipo_jugador
    WHERE equipo_id = p_equipo_id AND estado = 'ACTIVO';

    IF v_jugadores_activos = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El equipo debe tener al menos un jugador ACTIVO para inscribirse.';
    END IF;

    INSERT INTO inscripcion (torneo_id, equipo_id, fecha_pago, monto_pagado, estado_pago, puntos_acumulados)
    VALUES (
        p_torneo_id,
        p_equipo_id,
        CASE WHEN p_estado_pago = 'PAGADO' THEN NOW() ELSE NULL END,
        p_monto_pagado,
        p_estado_pago,
        0
    );

    COMMIT;
END //

-- Procedimiento 2: Programar una partida validando inscripciones y coherencia de equipos
CREATE PROCEDURE sp_programar_partida(
    IN p_torneo_id INT,
    IN p_equipo_local_id INT,
    IN p_equipo_visitante_id INT,
    IN p_fecha_hora DATETIME,
    IN p_fase VARCHAR(50)
)
BEGIN
    DECLARE v_local_habilitado INT DEFAULT 0;
    DECLARE v_visitante_habilitado INT DEFAULT 0;
    DECLARE v_estado_torneo VARCHAR(20);
    DECLARE v_inicio DATE;
    DECLARE v_fin DATE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_equipo_local_id = p_equipo_visitante_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un equipo no puede enfrentarse contra sí mismo.';
    END IF;

    SELECT estado, fecha_inicio, fecha_fin
    INTO v_estado_torneo, v_inicio, v_fin
    FROM torneo
    WHERE torneo_id = p_torneo_id
    FOR UPDATE;

    IF v_estado_torneo IS NULL OR v_estado_torneo NOT IN ('PROGRAMADO', 'EN_CURSO') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se programan partidas en torneos PROGRAMADOS o EN_CURSO.';
    END IF;

    IF DATE(p_fecha_hora) NOT BETWEEN v_inicio AND v_fin THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha de la partida está fuera de las fechas del torneo.';
    END IF;

    SELECT COUNT(*)
    INTO v_local_habilitado
    FROM inscripcion
    WHERE torneo_id = p_torneo_id
      AND equipo_id = p_equipo_local_id
      AND estado_pago IN ('PAGADO', 'EXENTO');

    SELECT COUNT(*)
    INTO v_visitante_habilitado
    FROM inscripcion
    WHERE torneo_id = p_torneo_id
      AND equipo_id = p_equipo_visitante_id
      AND estado_pago IN ('PAGADO', 'EXENTO');

    IF v_local_habilitado = 0 OR v_visitante_habilitado = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ambos equipos deben estar inscritos con pago PAGADO o EXENTO en el torneo.';
    END IF;

    INSERT INTO partida (torneo_id, equipo_local_id, equipo_visitante_id, fecha_hora, fase, estado)
    VALUES (p_torneo_id, p_equipo_local_id, p_equipo_visitante_id, p_fecha_hora, p_fase, 'PROGRAMADA');

    COMMIT;
END //

-- Procedimiento 3: Finalizar partida, asignar ganador y registrar MVP
CREATE PROCEDURE sp_registrar_resultado_partida(
    IN p_partida_id INT,
    IN p_puntaje_local INT,
    IN p_puntaje_visitante INT,
    IN p_mvp_jugador_id INT,
    IN p_mvp_kills INT,
    IN p_mvp_deaths INT,
    IN p_mvp_assists INT
)
BEGIN
    DECLARE v_local_id INT;
    DECLARE v_visitante_id INT;
    DECLARE v_ganador_id INT;
    DECLARE v_estado_actual VARCHAR(20);
    DECLARE v_pertenece_al_encuentro INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT equipo_local_id, equipo_visitante_id, estado
    INTO v_local_id, v_visitante_id, v_estado_actual
    FROM partida
    WHERE partida_id = p_partida_id
    FOR UPDATE;

    IF v_local_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La partida indicada no existe.';
    END IF;

    IF v_estado_actual = 'FINALIZADA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La partida ya fue finalizada previamente.';
    END IF;

    IF v_estado_actual = 'CANCELADA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede registrar el resultado de una partida cancelada.';
    END IF;

    IF p_puntaje_local < 0 OR p_puntaje_visitante < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Los puntajes no pueden ser negativos.';
    END IF;

    IF p_puntaje_local = p_puntaje_visitante THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Las llaves eliminatorias no permiten empate; debe haber un ganador.';
    END IF;

    SET v_ganador_id = IF(p_puntaje_local > p_puntaje_visitante, v_local_id, v_visitante_id);

    SELECT COUNT(*)
    INTO v_pertenece_al_encuentro
    FROM equipo_jugador
    WHERE jugador_id = p_mvp_jugador_id
      AND equipo_id IN (v_local_id, v_visitante_id);

    IF v_pertenece_al_encuentro = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El jugador MVP debe pertenecer a uno de los dos equipos de la partida.';
    END IF;

    -- Actualiza la partida (dispara trg_actualizar_puntos_partida automáticamente)
    UPDATE partida
    SET puntaje_local = p_puntaje_local,
        puntaje_visitante = p_puntaje_visitante,
        ganador_id = v_ganador_id,
        estado = 'FINALIZADA'
    WHERE partida_id = p_partida_id;

    -- Inserta o actualiza la estadística del jugador MVP
    INSERT INTO estadistica_partida (partida_id, jugador_id, kills, deaths, assists, mvp)
    VALUES (p_partida_id, p_mvp_jugador_id, p_mvp_kills, p_mvp_deaths, p_mvp_assists, TRUE)
    ON DUPLICATE KEY UPDATE
        kills = p_mvp_kills,
        deaths = p_mvp_deaths,
        assists = p_mvp_assists,
        mvp = TRUE;

    COMMIT;
END //

DELIMITER ;