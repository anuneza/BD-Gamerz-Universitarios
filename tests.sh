#!/bin/bash
# Prueba de punta a punta. Recarga la base antes: borra los datos.
B=http://127.0.0.1:8000/api
run() { exp=$1; shift; got=$(curl -s -o /tmp/r -w '%{http_code}' "$@"); [ "$got" = "$exp" ] && s=OK || s=FAIL; echo "$s $got ${*: -1} $(head -c 130 /tmp/r)"; }
J=(-H 'Content-Type: application/json')
O=(-u 'organizador:Orga2026*'); C=(-u 'capitan:Capi2026*'); A=(-u 'admin_esports:Admin2026*')
run 200 $B/yo
run 200 "${O[@]}" $B/yo
run 401 -u organizador:mala $B/yo
run 200 $B/videojuegos
run 200 $B/equipos
run 200 $B/equipos/1
run 404 $B/equipos/999
run 403 $B/jugadores
run 200 "${C[@]}" $B/jugadores/1
P='{"nickname":"Prueba90","nombre_real":"Ana Prueba","correo":"ana@unal.edu.co","fecha_nacimiento":"2004-01-01"}'
run 403 "${J[@]}" -d "$P" $B/jugadores
run 201 "${C[@]}" "${J[@]}" -d "$P" $B/jugadores
run 409 "${C[@]}" "${J[@]}" -d "$P" $B/jugadores
run 200 "${C[@]}" "${J[@]}" -X PUT -d "${P/Ana Prueba/Ana Maria}" $B/jugadores/125
run 200 "${A[@]}" -X DELETE $B/jugadores/125
run 201 "${C[@]}" "${J[@]}" -d "${P/Prueba90/Septimo}" $B/jugadores
ID=$(grep -o '"jugador_id":[0-9]*' /tmp/r | cut -d: -f2)
run 409 "${C[@]}" "${J[@]}" -d "{\"equipo_id\":1,\"jugador_id\":$ID,\"rol_juego\":\"Duelist\",\"fecha_ingreso\":\"2026-12-13\"}" $B/plantillas
run 201 "${C[@]}" "${J[@]}" -d '{"torneo_id":11,"equipo_id":1,"monto_pagado":150000,"estado_pago":"PAGADO"}' $B/inscripciones
run 409 "${C[@]}" "${J[@]}" -d '{"torneo_id":11,"equipo_id":5,"monto_pagado":0,"estado_pago":"EXENTO"}' $B/inscripciones
run 409 "${C[@]}" "${J[@]}" -d '{"torneo_id":1,"equipo_id":1,"estado_pago":"PAGADO"}' $B/inscripciones
run 201 "${O[@]}" "${J[@]}" -d '{"torneo_id":11,"equipo_id":2,"monto_pagado":150000,"estado_pago":"PAGADO"}' $B/inscripciones
M='{"torneo_id":11,"equipo_local_id":1,"equipo_visitante_id":2,"fecha_hora":"2027-03-10T18:00:00","fase":"Final"}'
run 403 "${C[@]}" "${J[@]}" -d "$M" $B/partidas
run 409 "${O[@]}" "${J[@]}" -d "${M/2027-03-10/2027-09-10}" $B/partidas
run 201 "${O[@]}" "${J[@]}" -d "$M" $B/partidas
R='{"puntaje_local":2,"puntaje_visitante":1,"mvp_jugador_id":1,"mvp_kills":20,"mvp_deaths":0,"mvp_assists":9}'
run 409 "${O[@]}" "${J[@]}" -d "${R/:1,\"mvp_j/:2,\"mvp_j}" $B/partidas/31/resultado
run 200 "${O[@]}" "${J[@]}" -d "$R" $B/partidas/31/resultado
run 409 "${O[@]}" "${J[@]}" -d "$R" $B/partidas/31/resultado
run 200 "$B/partidas?torneo_id=11"
run 200 "$B/vistas/posiciones?torneo_id=11"
run 200 "$B/vistas/ranking?limite=3"
run 200 "$B/vistas/cuadro?torneo_id=11"
run 200 "$B/funciones/kda?kills=10&deaths=0&assists=5"
run 200 "${O[@]}" $B/funciones/edad/1
T='{"juego_id":3,"nombre":"Copa Test","fecha_inicio":"2027-05-01","fecha_fin":"2027-05-20","premio_total":1000}'
run 201 "${O[@]}" "${J[@]}" -d "$T" $B/torneos
run 422 "${O[@]}" "${J[@]}" -d "${T/2027-05-20/2027-01-01}" $B/torneos
run 200 "${O[@]}" -X DELETE $B/torneos/12
run 409 "${A[@]}" -X DELETE $B/torneos/1
