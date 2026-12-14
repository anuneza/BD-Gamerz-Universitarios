SET NAMES utf8mb4;
USE esports_torneos;

-- C1. Equipos de la Universidad Nacional y su videojuego (JOIN)
SELECT e.nombre AS equipo, v.nombre AS videojuego
FROM equipo e JOIN videojuego v ON v.juego_id = e.juego_id
WHERE e.universidad = 'Universidad Nacional de Colombia';

-- C2. Jugadores de un equipo (JOIN)
SELECT j.nickname, ej.rol_juego, ej.estado
FROM equipo_jugador ej JOIN jugador j ON j.jugador_id = ej.jugador_id
WHERE ej.equipo_id = 1;

-- C3. Campeon de cada torneo (JOIN)
SELECT t.nombre AS torneo, e.nombre AS campeon, e.universidad
FROM partida p
JOIN torneo t ON t.torneo_id = p.torneo_id
JOIN equipo e ON e.equipo_id = p.ganador_id
WHERE p.fase = 'Final' AND p.estado = 'FINALIZADA';

-- C4. Recaudo por torneo (agregacion)
SELECT t.nombre AS torneo, COUNT(*) AS equipos, SUM(i.monto_pagado) AS recaudo
FROM inscripcion i JOIN torneo t ON t.torneo_id = i.torneo_id
WHERE i.estado_pago = 'PAGADO'
GROUP BY t.torneo_id, t.nombre;

-- C5. Universidades por victorias (agregacion)
SELECT e.universidad, COUNT(*) AS victorias
FROM partida p JOIN equipo e ON e.equipo_id = p.ganador_id
GROUP BY e.universidad
ORDER BY victorias DESC, e.universidad;

-- C6. Top 10 jugadores por kills (agregacion)
SELECT j.nickname, SUM(ep.kills) AS kills, COUNT(*) AS partidas
FROM estadistica_partida ep JOIN jugador j ON j.jugador_id = ep.jugador_id
GROUP BY j.jugador_id, j.nickname
ORDER BY kills DESC, j.nickname
LIMIT 10;

-- C7. Partidas perfectas: jugadores sin muertes (funcion)
SELECT j.nickname, ep.partida_id, ep.kills, ep.assists,
       fn_calcular_kda(ep.kills, ep.deaths, ep.assists) AS kda
FROM estadistica_partida ep JOIN jugador j ON j.jugador_id = ep.jugador_id
WHERE ep.deaths = 0;

-- C8. Jugadores que nunca han sido MVP (diferencia)
SELECT j.nickname
FROM jugador j
WHERE NOT EXISTS (SELECT 1 FROM estadistica_partida ep
                  WHERE ep.jugador_id = j.jugador_id AND ep.mvp = TRUE);

-- C9. Videojuegos con equipos de 5 o mas jugadores (seleccion)
SELECT nombre, genero, max_jugadores_equipo
FROM videojuego
WHERE max_jugadores_equipo >= 5;

-- C10. Torneos con premio superior al promedio (agregacion y subconsulta)
SELECT nombre, premio_total
FROM torneo
WHERE premio_total > (SELECT AVG(premio_total) FROM torneo)
ORDER BY premio_total DESC;
