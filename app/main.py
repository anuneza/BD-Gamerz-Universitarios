"""API REST de torneos universitarios de esports."""
import re
from pathlib import Path

from fastapi import Depends, FastAPI, HTTPException, Request
from fastapi.responses import FileResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy import func, inspect, select, text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.orm import Session

from . import models as m
from . import schemas as s
from .db import currentUser, getSession

app = FastAPI(title="Torneos Universitarios de Esports")
staticDir = Path(__file__).parent / "static"
app.mount("/static", StaticFiles(directory=staticDir), name="static")


@app.exception_handler(DBAPIError)
def dbError(request: Request, exc: DBAPIError):
    args = getattr(exc.orig, "args", ())
    code, message = (args[0], str(args[-1])) if args else (0, "Error de base de datos")
    if code == 1045:
        return JSONResponse({"detail": "Usuario o contrasena incorrectos."}, 401)
    if code in (1044, 1142, 1143, 1370):
        return JSONResponse({"detail": "Tu rol no tiene permiso para esta operacion."}, 403)
    if code == 1644:  # SIGNAL de triggers y procedimientos
        return JSONResponse({"detail": message}, 409)
    if code == 1062:
        return JSONResponse({"detail": "Ya existe un registro con esos datos."}, 409)
    if code in (1451, 1452):
        return JSONResponse({"detail": "La operacion rompe una relacion entre tablas."}, 409)
    if code in (3819, 1264, 1406):
        return JSONResponse({"detail": "Un valor no cumple las restricciones de la tabla."}, 422)
    if code == 2003:
        return JSONResponse({"detail": "No hay conexion con MySQL."}, 503)
    return JSONResponse({"detail": "Error de base de datos."}, 500)


def asDict(row):
    return {c.key: getattr(row, c.key) for c in inspect(row).mapper.column_attrs}


def listAll(session, query):
    return [asDict(r) for r in session.scalars(query)]


def findOr404(session, model, key):
    row = session.get(model, key)
    if row is None:
        raise HTTPException(404, "No encontrado")
    return row


@app.get("/", include_in_schema=False)
def home():
    return FileResponse(staticDir / "index.html")


@app.get("/api/yo")
def whoAmI(session: Session = Depends(getSession), user=Depends(currentUser)):
    role = session.execute(text("SELECT CURRENT_ROLE()")).scalar()
    return {"usuario": user[0], "rol": role.replace("`", "").split("@")[0]}


@app.get("/api/videojuegos")
def listGames(session: Session = Depends(getSession)):
    return listAll(session, select(m.Videojuego).order_by(m.Videojuego.juego_id))


def addCrud(path, model, schema):
    """Registra GET (lista y detalle), POST, PUT y DELETE para una tabla."""
    key = inspect(model).primary_key[0]

    def listRows(session: Session = Depends(getSession)):
        return listAll(session, select(model).order_by(key))

    def getRow(itemId: int, session: Session = Depends(getSession)):
        return asDict(findOr404(session, model, itemId))

    def createRow(data: schema, session: Session = Depends(getSession)):
        row = model(**data.model_dump())
        session.add(row)
        session.commit()
        return asDict(row)

    def updateRow(itemId: int, data: schema, session: Session = Depends(getSession)):
        row = findOr404(session, model, itemId)
        for field, value in data.model_dump().items():
            setattr(row, field, value)
        session.commit()
        return asDict(row)

    def deleteRow(itemId: int, session: Session = Depends(getSession)):
        session.delete(findOr404(session, model, itemId))
        session.commit()
        return {"eliminado": itemId}

    name = path.strip("/")
    app.get(f"/api{path}", name=f"list_{name}")(listRows)
    app.get(f"/api{path}/{{itemId}}", name=f"get_{name}")(getRow)
    app.post(f"/api{path}", status_code=201, name=f"create_{name}")(createRow)
    app.put(f"/api{path}/{{itemId}}", name=f"update_{name}")(updateRow)
    app.delete(f"/api{path}/{{itemId}}", name=f"delete_{name}")(deleteRow)


addCrud("/equipos", m.Equipo, s.EquipoIn)
addCrud("/jugadores", m.Jugador, s.JugadorIn)
addCrud("/torneos", m.Torneo, s.TorneoIn)


@app.post("/api/plantillas", status_code=201)
def addToRoster(data: s.PlantillaIn, session: Session = Depends(getSession)):
    row = m.EquipoJugador(**data.model_dump())
    session.add(row)
    session.commit()  # dispara trg_validar_cupo_equipo
    return asDict(row)


@app.get("/api/partidas")
def listMatches(torneo_id: int | None = None, session: Session = Depends(getSession)):
    query = select(m.Partida).order_by(m.Partida.partida_id)
    if torneo_id:
        query = query.where(m.Partida.torneo_id == torneo_id)
    return listAll(session, query)


# Procedimientos almacenados
@app.post("/api/inscripciones", status_code=201)
def enrollTeam(data: s.InscripcionIn, session: Session = Depends(getSession)):
    session.execute(text("CALL sp_inscribir_equipo_torneo(:torneo_id, :equipo_id, "
                         ":monto_pagado, :estado_pago)"), data.model_dump())
    session.commit()
    return {"mensaje": "Equipo inscrito"}


@app.post("/api/partidas", status_code=201)
def scheduleMatch(data: s.PartidaIn, session: Session = Depends(getSession)):
    session.execute(text("CALL sp_programar_partida(:torneo_id, :equipo_local_id, "
                         ":equipo_visitante_id, :fecha_hora, :fase)"), data.model_dump())
    session.commit()
    return {"mensaje": "Partida programada"}


@app.post("/api/partidas/{partidaId}/resultado")
def saveResult(partidaId: int, data: s.ResultadoIn, session: Session = Depends(getSession)):
    session.execute(text("CALL sp_registrar_resultado_partida(:partida_id, :puntaje_local, "
                         ":puntaje_visitante, :mvp_jugador_id, :mvp_kills, :mvp_deaths, "
                         ":mvp_assists)"), {"partida_id": partidaId, **data.model_dump()})
    session.commit()
    return {"mensaje": "Resultado registrado"}


# Funciones
@app.get("/api/funciones/kda")
def kda(kills: int, deaths: int, assists: int, session: Session = Depends(getSession)):
    value = session.scalar(select(func.fn_calcular_kda(kills, deaths, assists)))
    return {"kda": float(value)}


@app.get("/api/funciones/edad/{jugadorId}")
def age(jugadorId: int, session: Session = Depends(getSession)):
    player = findOr404(session, m.Jugador, jugadorId)
    value = session.scalar(select(func.fn_edad_jugador(player.fecha_nacimiento)))
    return {"jugador_id": jugadorId, "nickname": player.nickname, "edad": value}


# Tablas y consultas (solo lectura; MySQL decide quien puede ver cada una)
tables = {t.__tablename__: t for t in (m.Videojuego, m.Torneo, m.Equipo, m.Jugador, m.EquipoJugador,
                                       m.Inscripcion, m.Partida, m.EstadisticaPartida)}
queriesFile = Path(__file__).parent.parent / "sql" / "04_consultas.sql"


@app.get("/api/tablas/{nombre}")
def tableRows(nombre: str, session: Session = Depends(getSession)):
    if nombre not in tables:
        raise HTTPException(404, "Tabla desconocida")
    model = tables[nombre]
    return listAll(session, select(model).order_by(*inspect(model).primary_key))


def loadQueries():
    parts = re.split(r"^-- (C\d+)\. (.*)$", queriesFile.read_text(encoding="utf-8"), flags=re.M)
    return [{"id": key, "titulo": title.strip(), "sql": sql.strip()}
            for key, title, sql in zip(parts[1::3], parts[2::3], parts[3::3])]


@app.get("/api/consultas")
def listQueries():
    return loadQueries()


@app.get("/api/consultas/{queryId}")
def runQuery(queryId: str, session: Session = Depends(getSession)):
    query = next((q for q in loadQueries() if q["id"] == queryId), None)
    if query is None:
        raise HTTPException(404, "Consulta desconocida")
    result = session.execute(text(query["sql"].rstrip(";")))
    return [dict(row) for row in result.mappings()]


# Vistas
@app.get("/api/vistas/posiciones")
def standings(torneo_id: int | None = None, session: Session = Depends(getSession)):
    t = m.TablaPosiciones
    query = select(t).order_by(t.torneo_id, t.puntos_acumulados.desc(), t.victorias.desc())
    if torneo_id:
        query = query.where(t.torneo_id == torneo_id)
    return listAll(session, query)


@app.get("/api/vistas/ranking")
def ranking(limite: int = 20, session: Session = Depends(getSession)):
    r = m.RankingJugador
    query = select(r).order_by(r.kda_global.desc(), r.premios_mvp.desc(), r.nickname)
    return listAll(session, query.limit(max(1, min(limite, 200))))


@app.get("/api/vistas/cuadro")
def bracket(torneo_id: int | None = None, session: Session = Depends(getSession)):
    c = m.CuadroTorneo
    query = select(c).order_by(c.torneo_id, c.partida_id)
    if torneo_id:
        query = query.where(c.torneo_id == torneo_id)
    return listAll(session, query)
