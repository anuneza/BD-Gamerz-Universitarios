SET NAMES utf8mb4;
-- Roles y permisos (ejecutar como root, despues de 01 y 02).
-- Las contrasenas son de demostracion: cambiarlas fuera del entorno local.
USE esports_torneos;

DROP USER IF EXISTS 'admin_esports'@'localhost', 'organizador'@'localhost',
                    'capitan'@'localhost', 'visitante'@'localhost';
DROP ROLE IF EXISTS rol_admin, rol_organizador, rol_capitan, rol_consulta;

CREATE ROLE rol_admin, rol_organizador, rol_capitan, rol_consulta;

-- Administrador: control total sobre la base
GRANT ALL PRIVILEGES ON esports_torneos.* TO rol_admin;

-- Organizador: torneos, inscripciones, partidas y resultados
GRANT SELECT, EXECUTE ON esports_torneos.* TO rol_organizador;
GRANT INSERT, UPDATE, DELETE ON esports_torneos.torneo TO rol_organizador;
GRANT INSERT, UPDATE ON esports_torneos.inscripcion TO rol_organizador;
GRANT INSERT, UPDATE ON esports_torneos.partida TO rol_organizador;
GRANT INSERT, UPDATE ON esports_torneos.estadistica_partida TO rol_organizador;

-- Capitan: gestiona jugadores, plantillas e inscripciones
GRANT SELECT ON esports_torneos.* TO rol_capitan;
GRANT INSERT, UPDATE ON esports_torneos.jugador TO rol_capitan;
GRANT INSERT, UPDATE ON esports_torneos.equipo_jugador TO rol_capitan;
GRANT EXECUTE ON PROCEDURE esports_torneos.sp_inscribir_equipo_torneo TO rol_capitan;
GRANT EXECUTE ON FUNCTION esports_torneos.fn_calcular_kda TO rol_capitan;
GRANT EXECUTE ON FUNCTION esports_torneos.fn_edad_jugador TO rol_capitan;

-- Consulta (publico): sin acceso a correos ni fechas de nacimiento
GRANT SELECT ON esports_torneos.videojuego TO rol_consulta;
GRANT SELECT ON esports_torneos.torneo TO rol_consulta;
GRANT SELECT ON esports_torneos.equipo TO rol_consulta;
GRANT SELECT ON esports_torneos.partida TO rol_consulta;
GRANT SELECT ON esports_torneos.vw_tabla_posiciones TO rol_consulta;
GRANT SELECT ON esports_torneos.vw_ranking_jugadores TO rol_consulta;
GRANT SELECT ON esports_torneos.vw_cuadro_torneos TO rol_consulta;
GRANT EXECUTE ON FUNCTION esports_torneos.fn_calcular_kda TO rol_consulta;

CREATE USER 'admin_esports'@'localhost' IDENTIFIED BY 'Admin2026*';
CREATE USER 'organizador'@'localhost'   IDENTIFIED BY 'Orga2026*';
CREATE USER 'capitan'@'localhost'       IDENTIFIED BY 'Capi2026*';
CREATE USER 'visitante'@'localhost'     IDENTIFIED BY 'Visita2026*';

GRANT rol_admin TO 'admin_esports'@'localhost';
GRANT rol_organizador TO 'organizador'@'localhost';
GRANT rol_capitan TO 'capitan'@'localhost';
GRANT rol_consulta TO 'visitante'@'localhost';

SET DEFAULT ROLE ALL TO 'admin_esports'@'localhost', 'organizador'@'localhost',
                        'capitan'@'localhost', 'visitante'@'localhost';
