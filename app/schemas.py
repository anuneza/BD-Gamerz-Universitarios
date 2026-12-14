"""Validacion de los datos que llegan por HTTP."""
from datetime import date, datetime
from decimal import Decimal
from typing import Literal

from pydantic import BaseModel, Field

EstadoTorneo = Literal["PROGRAMADO", "EN_CURSO", "FINALIZADO", "CANCELADO"]


class EquipoIn(BaseModel):
    juego_id: int
    nombre: str = Field(min_length=1, max_length=100)
    tag: str = Field(min_length=1, max_length=10)
    fecha_fundacion: date
    universidad: str = Field(min_length=1, max_length=120)


class JugadorIn(BaseModel):
    nickname: str = Field(min_length=1, max_length=50)
    nombre_real: str = Field(min_length=1, max_length=120)
    correo: str = Field(pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$", max_length=120)
    pais: str = Field("Colombia", max_length=60)
    fecha_nacimiento: date


class TorneoIn(BaseModel):
    juego_id: int
    nombre: str = Field(min_length=1, max_length=120)
    fecha_inicio: date
    fecha_fin: date
    premio_total: Decimal = Field(0, ge=0)
    estado: EstadoTorneo = "PROGRAMADO"


class PlantillaIn(BaseModel):
    equipo_id: int
    jugador_id: int
    rol_juego: str = Field(min_length=1, max_length=40)
    es_titular: bool = True
    fecha_ingreso: date
    estado: Literal["ACTIVO", "SUPLENTE", "INACTIVO"] = "ACTIVO"


class InscripcionIn(BaseModel):
    torneo_id: int
    equipo_id: int
    monto_pagado: Decimal = Field(0, ge=0)
    estado_pago: Literal["PENDIENTE", "PAGADO", "EXENTO", "RECHAZADO"] = "PENDIENTE"


class PartidaIn(BaseModel):
    torneo_id: int
    equipo_local_id: int
    equipo_visitante_id: int
    fecha_hora: datetime
    fase: str = Field(min_length=1, max_length=50)


class ResultadoIn(BaseModel):
    puntaje_local: int = Field(ge=0)
    puntaje_visitante: int = Field(ge=0)
    mvp_jugador_id: int
    mvp_kills: int = Field(ge=0)
    mvp_deaths: int = Field(ge=0)
    mvp_assists: int = Field(ge=0)
