"""Conexion: cada peticion usa el usuario MySQL de quien la hace, asi la BD aplica los roles."""
import os

from fastapi import Depends, HTTPException
from fastapi.security import HTTPBasic, HTTPBasicCredentials
from sqlalchemy import create_engine
from sqlalchemy.engine import URL
from sqlalchemy.orm import Session
from sqlalchemy.pool import NullPool

dbHost = os.getenv("DB_HOST", "127.0.0.1")
dbPort = int(os.getenv("DB_PORT", "3306"))
dbName = os.getenv("DB_NAME", "esports_torneos")
visitorUser = os.getenv("VISITOR_USER", "visitante")
visitorPassword = os.getenv("VISITOR_PASSWORD", "Visita2026*")

basic = HTTPBasic(auto_error=False)


def currentUser(credentials: HTTPBasicCredentials | None = Depends(basic)):
    if credentials is None:
        return visitorUser, visitorPassword
    return credentials.username, credentials.password


def getSession(user=Depends(currentUser)):
    url = URL.create("mysql+pymysql", username=user[0], password=user[1], host=dbHost,
                     port=dbPort, database=dbName, query={"charset": "utf8mb4"})
    if user[0] == "root":
        raise HTTPException(403, "Usa un usuario de la aplicacion, no root.")
    engine = create_engine(url, poolclass=NullPool)
    try:
        with Session(engine) as session:
            yield session
    finally:
        engine.dispose()
